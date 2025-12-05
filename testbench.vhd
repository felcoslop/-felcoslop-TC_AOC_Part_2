-- Testbench - Processador MIPS Pipeline com Cache (Parte 2)
-- Valida: Forwarding, Stall, Flush, Cache e todos os testes da Parte 1

library IEEE;
use IEEE.STD_LOGIC_1164.ALL;
use IEEE.NUMERIC_STD.ALL;

entity testbench is
end testbench;

architecture Behavioral of testbench is
    
    component processador_mips is
        Port (
            clk   : in STD_LOGIC;
            reset : in STD_LOGIC
        );
    end component;
    
    signal clk   : STD_LOGIC := '0';
    signal reset : STD_LOGIC := '1';
    
    constant CLK_PERIOD : time := 10 ns;
    
    signal cycle_count : integer := 0;
    signal sim_finished : boolean := false;
    
begin
    
    UUT : processador_mips
        port map (
            clk   => clk,
            reset => reset
        );
    
    -- Gerador de clock
    clk_process : process
    begin
        while not sim_finished loop
            clk <= '0';
            wait for CLK_PERIOD/2;
            clk <= '1';
            wait for CLK_PERIOD/2;
        end loop;
        wait;
    end process;
    
    -- Contador de ciclos
    cycle_counter : process(clk)
    begin
        if rising_edge(clk) then
            if reset = '0' then
                cycle_count <= cycle_count + 1;
            end if;
        end if;
    end process;
    
    -- Processo de teste
    test_process : process
    begin
        report "========================================";
        report "Testbench - Parte 2: PIPELINE";
        report "Processador MIPS com Hazard Detection";
        report "========================================";
        
        -- Reset
        reset <= '1';
        wait for CLK_PERIOD * 2;
        reset <= '0';
        
        report "Reset liberado. Pipeline iniciado.";
        report "";
        
        -- Espera execu????o (pipeline leva mais ciclos devido a stalls)
        wait for CLK_PERIOD * 100;
        
        report "========================================";
        report "Execu????o conclu??da ap??s 100 ciclos";
        report "========================================";
        report "";
        
        -- Valores esperados
        report "TESTE 1 - Load/Store: Esperado";
        report "  $s0 = 0x40200000 (2.5 FP)";
        report "  $s1 = 0x40400000 (3.0 FP)";
        report "  $s2 = 0x3FC00000 (1.5 FP)";
        report "";
        
        report "TESTE 2 - FADD: Esperado";
        report "  $s3 = 0x40B00000 (5.5 FP)";
        report "  Memoria[12] = 0x40B00000";
        report "";
        
        report "TESTE 3 - FSUB: Esperado";
        report "  $s4 = 0x40800000 (4.0 FP)";
        report "  Memoria[16] = 0x40800000";
        report "";
        
        report "TESTE 4 - FMUL: Esperado";
        report "  $s5 = 0x40F00000 (7.5 FP)";
        report "  Memoria[20] = 0x40F00000";
        report "";
        
        report "TESTE 5 - Inteiros: Esperado";
        report "  $t3 = 0x0000001E (30)";
        report "  $t7 = 0x00000001 (1)";
        report "  Memoria[32] = 0x0000001E";
        report "";
        
        report "TESTE 6 - Forwarding EX->EX: Esperado";
        report "  $s6 = 0x0000000F (15)";
        report "  $s7 = 0x0000000A (10) - ap??s forwarding";
        report "  Nota: Pipeline deve fazer forwarding sem stalls";
        report "";
        
        report "TESTE 7 - Load-Use Hazard (Stall): Esperado";
        report "  $a1 = 2*$a0 (valor de $a0)";
        report "  Nota: Deve ocorrer 1 ciclo de STALL";
        report "";
        
        report "TESTE 8 - Branch (Flush): Esperado";
        report "  $a3 = 0x0000007B (123)";
        report "  Nota: Instru????o ap??s branch deve ser FLUSHED";
        report "  Se $a3 = 99, o flush NAO funcionou!";
        report "";
        
        report "TESTE 9 - Cache: Esperado";
        report "  Primeiro acesso: CACHE MISS";
        report "  Segundo acesso mesmo endere??o: CACHE HIT";
        report "  Nota: Verifique sinais cache_hit/cache_miss no waveform";
        report "";
        
        report "TESTE 10 - Branch NOT Taken: Esperado";
        report "  $t8 = 0x00000006 (6)";
        report "  $t9 = 0x00000007 (7)";
        report "  Nota: Instrucao apos branch NAO tomado deve executar";
        report "";
        
        report "TESTE 11 - ADDI: Esperado";
        report "  $s7 = 0x00000032 (50) - valor final";
        report "";

        report "========================================";
        report "OBSERVACOES IMPORTANTES (Parte 2):";
        report "========================================";
        report "1. FORWARDING:";
        report "   - Verifique sinais forward_A e forward_B";
        report "   - Valores: 00=sem forward, 01=MEM, 10=EX";
        report "";
        report "2. STALL (Load-Use):";
        report "   - Verifique sinais stall_IF e stall_ID";
        report "   - Pipeline deve PARAR por 1 ciclo";
        report "";
        report "3. FLUSH (Branch):";
        report "   - Verifique sinais flush_ID e flush_EX";
        report "   - Instru????es ap??s branch s??o ANULADAS";
        report "";
        report "4. CACHE:";
        report "   - Verifique sinais cache_hit, cache_miss";
        report "   - Miss = stall at?? buscar da mem??ria";
        report "";
        report "5. CICLOS:";
        report "   - Pipeline executa MAIS ciclos que single-cycle";
        report "   - Devido a: stalls (load-use) e bubbles (branch)";
        report "";
        
        report "========================================";
        report "TESTBENCH PARTE 2 CONCLUIDO";
        report "========================================";
        
        sim_finished <= true;
        wait;
        
    end process;
    
end Behavioral;

