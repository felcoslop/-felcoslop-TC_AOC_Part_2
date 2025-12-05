-- Memoria de Instrucoes - ROM
-- Programa de Teste da Parte 2: Pipeline com Forwarding, Stall, Flush e Cache
-- Inclui todos os testes da Parte 1 + novos testes de hazards

library IEEE;
use IEEE.STD_LOGIC_1164.ALL;
use IEEE.NUMERIC_STD.ALL;

entity memoria_instrucoes is
    Port ( 
        endereco   : in  STD_LOGIC_VECTOR(31 downto 0);
        instrucao  : out STD_LOGIC_VECTOR(31 downto 0)
    );
end memoria_instrucoes;

architecture Behavioral of memoria_instrucoes is
    type mem_array is array (0 to 255) of STD_LOGIC_VECTOR(31 downto 0);
    
    signal memoria : mem_array := (
        -- Inicializacao
        0  => x"3C081001",  -- lui  $t0, 0x1001                # $t0 = 0x10010000
        
        -- TESTE 1: Load/Store
        1  => x"8D100000",  -- lw   $s0, 0($t0)                # $s0 = 2.5
        2  => x"8D110004",  -- lw   $s1, 4($t0)                # $s1 = 3.0
        3  => x"8D120008",  -- lw   $s2, 8($t0)                # $s2 = 1.5
        
        -- TESTE 2: FADD
        4  => x"02119823",  -- fadd $s3, $s0, $s1              # $s3 = 5.5 (funct=0x23)
        5  => x"AD13000C",  -- sw   $s3, 12($t0)
        
        -- TESTE 3: FSUB
        6  => x"0272A026",  -- fsub $s4, $s3, $s2              # $s4 = 4.0 (funct=0x26)
        7  => x"AD140010",  -- sw   $s4, 16($t0)
        
        -- TESTE 4: FMUL
        8  => x"0211A827",  -- fmul $s5, $s0, $s1              # $s5 = 7.5 (funct=0x27)
        9  => x"AD150014",  -- sw   $s5, 20($t0)
        
        -- TESTE 5: Operacoes de Inteiros
        10 => x"8D090018",  -- lw   $t1, 24($t0)               # $t1 = 10
        11 => x"8D0A001C",  -- lw   $t2, 28($t0)               # $t2 = 20
        12 => x"012A5820",  -- add  $t3, $t1, $t2              # $t3 = 30
        13 => x"014A6022",  -- sub  $t4, $t2, $t1              # $t4 = 10
        14 => x"012A6824",  -- and  $t5, $t1, $t2              # $t5 = 0
        15 => x"012A7025",  -- or   $t6, $t1, $t2              # $t6 = 30
        16 => x"012A782A",  -- slt  $t7, $t1, $t2              # $t7 = 1
        17 => x"AD0B0020",  -- sw   $t3, 32($t0)
        
        -- TESTE 6: Forwarding EX->EX
        18 => x"2018000A",  -- addi $t8, $zero, 10             # $t8 = 10
        19 => x"20190005",  -- addi $t9, $zero, 5              # $t9 = 5
        20 => x"0319B020",  -- add  $s6, $t8, $t9              # $s6 = 15 (forwarding!)
        21 => x"02D9B822",  -- sub  $s7, $s6, $t9              # $s7 = 10 (forwarding!)
        
        -- TESTE 7: Load-Use Hazard (Stall)
        22 => x"8D040000",  -- lw   $a0, 0($t0)                # $a0 = 2.5 (LOAD)
        23 => x"00842820",  -- add  $a1, $a0, $a0              # STALL aqui!
        
        -- TESTE 8: Branch (Flush)
        24 => x"20060001",  -- addi $a2, $zero, 1              # $a2 = 1
        25 => x"10C60001",  -- beq  $a2, $a2, +1               # Branch TOMADO -> flush
        26 => x"20E70063",  -- addi $a3, $a3, 99               # FLUSH (n?o executa)
        27 => x"08000020",  -- j    end_test (end=32)          # FLUSH (n?o executa)
        28 => x"20E7007B",  -- addi $a3, $a3, 123              # Branch target (executa)
        
        -- TESTE 9: Cache Hits e Misses
        29 => x"8D020000",  -- lw   $v0, 0($t0)                # CACHE MISS
        30 => x"8D030000",  -- lw   $v1, 0($t0)                # CACHE HIT
        31 => x"8D040400",  -- lw   $a0, 1024($t0)             # Diferente
        32 => x"8D050000",  -- lw   $a1, 0($t0)                # CACHE HIT
        
        -- TESTE 10: Branch NOT Taken
        33 => x"20180005",  -- addi $t8, $zero, 5              # $t8 = 5
        34 => x"20190006",  -- addi $t9, $zero, 6              # $t9 = 6
        35 => x"13190001",  -- beq  $t8, $t9, +1               # Branch NAO TOMADO
        36 => x"23180001",  -- addi $t8, $t8, 1                # Executa ($t8 = 6)
        37 => x"23390001",  -- addi $t9, $t9, 1                # $t9 = 7
        
        -- TESTE 11: ADDI e Immediate
        38 => x"2017002A",  -- addi $s7, $zero, 42             # $s7 = 42
        39 => x"22F70008",  -- addi $s7, $s7, 8                # $s7 = 50
        
        -- Fim
        40 => x"08000028",  -- j    40 (loop infinito)
        
        others => x"00000000"  -- NOP
    );
    
begin
    
    process(endereco)
        variable index : integer;
    begin
        if is_x(endereco) then
            index := 0;
        else
            index := to_integer(unsigned(endereco(9 downto 2)));
        end if;
        
        if index >= 0 and index < 256 then
            instrucao <= memoria(index);
        else
            instrucao <= x"00000000";
        end if;
    end process;
    
end Behavioral;
