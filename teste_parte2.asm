# Programa de Teste - Parte 2: Pipeline e Cache
# Valida Forwarding, Stalls, Flushes e Cache Hits/Misses

.data
    # Endereços para teste de Cache (Mapeamento Direto)
    # Supondo cache pequena, endereços distantes colidem no mesmo índice
    var1: .word 10      # Endereço X
    var2: .word 20      # Endereço Y
    var3: .word 30      # Endereço Z

.text
.globl main

main:
    # --- TESTE 1: Forwarding (EX para EX) ---
    # Se falhar, $t1 pega valor antigo de $t0
    addi $t0, $zero, 15     # $t0 = 15
    addi $t1, $zero, 5      # $t1 = 5
    add  $t2, $t0, $t1      # $t2 = 20 (Produz no EX)
    sub  $t3, $t2, $t1      # $t3 = 20 - 5 = 15 (Consome no EX - Precisa Forwarding)

    # --- TESTE 2: Forwarding (MEM para EX) ---
    # Se falhar, $t5 pega valor antigo
    addi $t4, $zero, 100    # $t4 = 100
    add  $t5, $t4, $zero    # $t5 = 100
    # NOPs para garantir que t5 chegue ao WB se não houver forwarding
    nop
    nop
    add  $t6, $t5, $t4      # $t6 = 200 (Consome dado que estava em MEM/WB)

    # --- TESTE 3: Load-Use Hazard (Stall) ---
    # O processador DEVE parar 1 ciclo aqui
    lui  $s0, 0x1001        # Base address
    lw   $s1, 0($s0)        # Carrega var1 (10). Resultado só no final de MEM.
    add  $s2, $s1, $s1      # $s2 = 10 + 10 = 20. Tenta usar $s1 imediatamente.
                            # Se não houver Stall, $s2 será calculado errado.

    # --- TESTE 4: Control Hazard (Branch Flush) ---
    # O pipeline vai buscar as instruções erradas (addi $s7). Deve dar Flush nelas.
    beq  $t1, $t1, pula     # 5 == 5, DEVE pular
    addi $s7, $zero, 999    # NÃO DEVE EXECUTAR (Se $s7 = 999, falhou o Flush)
    addi $s7, $zero, 999    # NÃO DEVE EXECUTAR
pula:
    addi $s7, $zero, 777    # DEVE EXECUTAR ($s7 = 777)

    # --- TESTE 5: Cache Hit/Miss ---
    # Acesso 1: Miss (Traz para cache)
    lw   $t8, 4($s0)        # Carrega var2 (20). Miss Compulsório.
    # Acesso 2: Hit (Já está na cache)
    lw   $t9, 4($s0)        # Carrega var2 (20). Deve ser rápido (Hit).
    
    # Fim
    j fim
fim:
    j fim
