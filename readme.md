# Processador MIPS Pipeline - Parte 2

## Visão Geral

Esta é a implementação da **Parte 2** do projeto: transformação do processador MIPS de ciclo único em um **processador pipeline de 5 estágios** com tratamento completo de hazards e memória cache de dados.

## Arquitetura Pipeline

### Estágios do Pipeline

1. **IF (Instruction Fetch)**: Busca da instrução da memória
2. **ID (Instruction Decode)**: Decodificação e leitura dos registradores
3. **EX (Execute)**: Execução na ULA ou FPU
4. **MEM (Memory Access)**: Acesso à memória de dados (com cache)
5. **WB (Write Back)**: Escrita do resultado no banco de registradores

### Registradores de Pipeline

- `reg_IF_ID.vhd`: Entre IF e ID
- `reg_ID_EX.vhd`: Entre ID e EX
- `reg_EX_MEM.vhd`: Entre EX e MEM
- `reg_MEM_WB.vhd`: Entre MEM e WB

## Tratamento de Hazards

### 1. Data Hazards - Forwarding

**Problema**: Instrução precisa de um dado que ainda não foi escrito no banco de registradores.

**Solução**: Forwarding (antecipação) do dado direto do estágio EX ou MEM.

**Implementação** (`hazard_unit.vhd`):
- `forward_A`, `forward_B`: sinais de 2 bits
  - `00`: Sem forwarding (usa banco de registradores)
  - `01`: Forward do estágio MEM
  - `10`: Forward do estágio EX

**Teste**:
```assembly
addi $t8, $zero, 10    # $t8 = 10
add  $s6, $t8, $t9     # Usa $t8 imediatamente → FORWARDING!
```

### 2. Data Hazards - Stall (Load-Use)

**Problema**: Instrução usa imediatamente o dado de um LW (load-use hazard).

**Solução**: Inserir 1 bolha (NOP) no pipeline, paralisando por 1 ciclo.

**Implementação** (`hazard_unit.vhd`):
- `stall_IF`: Paralisa o PC
- `stall_ID`: Mantém IF/ID com a mesma instrução
- `flush_EX`: Insere NOP no ID/EX

**Teste**:
```assembly
lw  $a0, 0($t0)        # Carrega da memória
add $a1, $a0, $a0      # Usa imediatamente → STALL de 1 ciclo
```

### 3. Control Hazards - Flush (Branch)

**Problema**: Branch tomado, mas já buscamos instruções do caminho errado.

**Solução**: Flush (anular) as instruções em IF e ID.

**Implementação** (`hazard_unit.vhd`):
- `flush_ID`: Limpa reg_IF_ID
- `flush_EX`: Limpa reg_ID_EX
- `branch_taken`: Atualiza PC com endereço do branch

**Teste**:
```assembly
beq  $a2, $a2, target  # Branch TOMADO
addi $a3, $a3, 99      # FLUSHED (não executa)
target:
addi $a3, $a3, 123     # Executa (resultado: $a3 = 123)
```

## Memória Cache

### Especificações

- **Tipo**: Mapeamento direto
- **Tamanho**: 16KB (4096 linhas × 4 palavras)
- **Linha**: 4 palavras (16 bytes)
- **Política de Escrita**: Write-Through com No-Write-Allocate

### Endereçamento (32 bits)

- **Bits 31-16**: Tag (16 bits)
- **Bits 15-4**: Índice (12 bits = 4096 linhas)
- **Bits 3-2**: Offset do bloco (2 bits = 4 palavras)
- **Bits 1-0**: Offset do byte (ignorado)

### Operação

#### Leitura (LW):
1. **HIT**: Tag válido E tags iguais → retorna dado imediatamente
2. **MISS**: Stall do pipeline → busca bloco completo da memória → atualiza cache → libera pipeline

#### Escrita (SW - Write-Through):
1. Sempre escreve na memória principal
2. Se HIT na cache: atualiza cache também
3. Se MISS: não aloca (No-Write-Allocate)

### Teste:
```assembly
lw $v0, 0($t0)         # 1ª vez → CACHE MISS (stall)
lw $v1, 0($t0)         # Mesmo endereço → CACHE HIT (rápido)
lw $a0, 1024($t0)      # Endereço diferente → pode ser MISS
lw $a1, 0($t0)         # Volta ao primeiro → CACHE HIT
```

## Arquivos da Parte 2

### Novos Componentes (Pipeline)
- `reg_IF_ID.vhd`: Registrador IF/ID
- `reg_ID_EX.vhd`: Registrador ID/EX
- `reg_EX_MEM.vhd`: Registrador EX/MEM
- `reg_MEM_WB.vhd`: Registrador MEM/WB
- `hazard_unit.vhd`: Unidade de detecção e tratamento de hazards
- `cache_dados.vhd`: Cache de dados com mapeamento direto

### Modificados da Parte 1
- `processador_mips.vhd`: Reescrito para arquitetura pipeline
- `memoria_instrucoes.vhd`: Atualizado com código de teste da Parte 2

### Testes
- `teste_parte2.asm`: Programa assembly com todos os testes
- `testbench_parte2.vhd`: Testbench para validação

### Componentes Copiados (Sem Modificação)
- `unidade_controle.vhd`
- `banco_registradores.vhd`
- `ula_inteiros.vhd`
- `ula_control.vhd`
- `fpu_adder.vhd`
- `fpu_subtractor.vhd`
- `fpu_multiplier.vhd`
- `memoria_dados.vhd`

## Como Executar no EDA Playground

### Passo 1: Configuração
1. Acesse https://www.edaplayground.com
2. Selecione **VHDL** como linguagem
3. Selecione **GHDL 3.0.0** como simulador

### Passo 2: Upload dos Arquivos

**Ordem de compilação (importante)**:
1. `reg_IF_ID.vhd`
2. `reg_ID_EX.vhd`
3. `reg_EX_MEM.vhd`
4. `reg_MEM_WB.vhd`
5. `hazard_unit.vhd`
6. `cache_dados.vhd` (se implementada)
7. `memoria_instrucoes.vhd`
8. `memoria_dados.vhd`
9. `unidade_controle.vhd`
10. `banco_registradores.vhd`
11. `ula_control.vhd`
12. `ula_inteiros.vhd`
13. `fpu_adder.vhd`
14. `fpu_subtractor.vhd`
15. `fpu_multiplier.vhd`
16. `processador_mips.vhd`
17. `testbench_parte2.vhd` (testbench)

### Passo 3: Executar
1. Clique em **"Run"**
2. Aguarde a compilação e simulação
3. Verifique o console para resultados esperados

### Passo 4: Visualizar Waveform
1. Clique em **"Open EPWave"**
2. Adicione os sinais importantes (veja seção abaixo)

## Sinais Importantes para o Waveform

### Sinais Gerais
- `clk`: Clock do sistema
- `reset`: Reset
- `pc`: Program Counter

### Sinais de Hazard (hazard_unit)
- `forward_A`, `forward_B`: Sinais de forwarding
- `stall_IF`, `stall_ID`: Sinais de stall
- `flush_ID`, `flush_EX`: Sinais de flush
- `branch_taken`: Indica se branch foi tomado

### Sinais de Cache (se cache implementada)
- `cache_hit`: Cache HIT
- `cache_miss`: Cache MISS
- `stall`: Stall do pipeline por miss

### Sinais dos Estágios
- `instrucao_IF`: Instrução em IF
- `instrucao_ID`: Instrução em ID
- `rs_ID`, `rt_ID`: Registradores fonte em ID
- `rd_EX`, `rd_MEM`, `rd_WB`: Registrador destino em cada estágio

### Registradores Importantes
- `$s0-$s7` (registradores salvos)
- `$t0-$t9` (registradores temporários)
- `$a0-$a3` (argumentos)

## Resultados Esperados

### Teste 1-5: Compatibilidade com Parte 1
Todos os testes da Parte 1 devem passar com os mesmos resultados.

### Teste 6: Forwarding EX→EX
- **$s6 = 0x0000000F (15)**: Soma com forwarding
- **$s7 = 0x0000000A (10)**: Subtração com forwarding
- **Waveform**: `forward_A` e `forward_B` devem ser ≠ 00

### Teste 7: Load-Use Hazard (Stall)
- **$a1 = 2 × $a0**: Valor correto após stall
- **Waveform**: `stall_IF` e `stall_ID` = 1 por 1 ciclo

### Teste 8: Branch (Flush)
- **$a3 = 0x0000007B (123)**: Branch executou corretamente
- **Se $a3 = 99**: Flush NÃO funcionou!
- **Waveform**: `flush_ID` e `flush_EX` = 1 quando branch tomado

### Teste 9: Cache
- **Primeiro acesso**: Cache MISS (stall)
- **Segundo acesso (mesmo endereço)**: Cache HIT (sem stall)
- **Waveform**: Alternância entre `cache_hit` e `cache_miss`

### Teste 10: Branch NOT Taken
- **$t8 = 0x00000006 (6)**
- **$t9 = 0x00000007 (7)**
- Ambas as instruções após branch executam

## Análise de Desempenho

### Ciclos Esperados

**Parte 1 (Single-Cycle)**: 1 instrução = 1 ciclo = ~41 ciclos

**Parte 2 (Pipeline)**: ~50-60 ciclos devido a:
- Preenchimento do pipeline (5 ciclos iniciais)
- Stalls de load-use (~2-3 ciclos)
- Flushes de branches (~3-4 ciclos)
- Cache misses (~10-15 ciclos)

### CPI (Cycles Per Instruction)

**Ideal**: CPI = 1.0 (sem hazards)

**Real**: CPI ≈ 1.3-1.5 (com hazards)

## Validação

### ✓ Checklist de Funcionalidades

- [ ] **Forwarding**: Sinais `forward_A/B` ativos quando necessário
- [ ] **Stall**: Pipeline para por 1 ciclo em load-use
- [ ] **Flush**: Instruções após branch são anuladas
- [ ] **Cache HIT**: Acesso rápido a endereços recentes
- [ ] **Cache MISS**: Pipeline stalla durante busca
- [ ] **Todos os testes da Parte 1**: Resultados idênticos
- [ ] **Valores finais corretos**: Registradores com valores esperados

## Diferenças entre Parte 1 e Parte 2

| Aspecto | Parte 1 (Single-Cycle) | Parte 2 (Pipeline) |
|---------|------------------------|---------------------|
| **Arquitetura** | 1 estágio | 5 estágios |
| **CPI** | 1.0 (sempre) | ~1.3 (com hazards) |
| **Frequência** | Limitada pela instrução mais lenta | Limitada pelo estágio mais lento |
| **Hazards** | Não existem | Forwarding, Stall, Flush |
| **Cache** | Não tem | Mapeamento direto 16KB |
| **Complexidade** | Simples | Alta |
| **Desempenho** | Baixo | Alto (potencial) |

## Debugging

### Se os testes não passarem:

1. **Verifique o Waveform**: Identifique onde os sinais divergem
2. **Forwarding não funciona**: Verifique `hazard_unit.vhd` e MUXs de forwarding
3. **Stall não funciona**: Verifique sinais `stall_IF` e `stall_ID`
4. **Flush não funciona**: Verifique sinais `flush_ID` e `flush_EX`
5. **Cache não funciona**: Verifique máquina de estados em `cache_dados.vhd`
6. **Valores errados**: Compare com valores esperados no testbench

## Referências

- Patterson & Hennessy - "Organização e Projeto de Computadores" (Capítulos 4 e 5)
- Aulas 19 e 20: Pipeline e Hazards
- SPP-aula09: Hierarquia de Memória

## Conclusão

A Parte 2 demonstra a evolução do processador MIPS de uma arquitetura simples (single-cycle) para uma arquitetura de alto desempenho (pipeline) com tratamento completo de hazards e hierarquia de memória (cache).

O processador pipeline é significativamente mais complexo, mas oferece melhor desempenho através da execução paralela de múltiplas instruções.

