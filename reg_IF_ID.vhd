-- Registrador de Pipeline IF/ID
-- Armazena a instrucao e o PC+4 entre os estagios de Instruction Fetch e Instruction Decode
-- Suporta stall (para load-use hazard) e flush (para control hazard)

library IEEE;
use IEEE.STD_LOGIC_1164.ALL;

entity reg_IF_ID is
    Port ( 
        clk        : in  STD_LOGIC;
        reset      : in  STD_LOGIC;
        enable     : in  STD_LOGIC;  -- 0 = stall (mantem valores), 1 = atualiza
        flush      : in  STD_LOGIC;  -- 1 = limpa (insere NOP)
        
        -- Entradas do estagio IF
        pc_plus4_in   : in  STD_LOGIC_VECTOR(31 downto 0);
        instrucao_in  : in  STD_LOGIC_VECTOR(31 downto 0);
        
        -- Saidas para o estagio ID
        pc_plus4_out  : out STD_LOGIC_VECTOR(31 downto 0);
        instrucao_out : out STD_LOGIC_VECTOR(31 downto 0)
    );
end reg_IF_ID;

architecture Behavioral of reg_IF_ID is
    -- NOP instruction (add $0, $0, $0)
    constant NOP : STD_LOGIC_VECTOR(31 downto 0) := x"00000000";
begin
    
    process(clk, reset)
    begin
        if reset = '1' then
            -- Reset: limpa tudo
            pc_plus4_out  <= (others => '0');
            instrucao_out <= NOP;
            
        elsif rising_edge(clk) then
            if flush = '1' then
                -- Flush: insere NOP (anula instrucao)
                pc_plus4_out  <= (others => '0');
                instrucao_out <= NOP;
                
            elsif enable = '1' and not is_x(enable) then
                -- Atualiza normalmente
                pc_plus4_out  <= pc_plus4_in;
                instrucao_out <= instrucao_in;
                
            -- else: enable = 0 -> stall, mantem valores atuais
            end if;
        end if;
    end process;
    
end Behavioral;

