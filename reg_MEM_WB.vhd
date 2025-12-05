-- Registrador de Pipeline MEM/WB
-- Armazena dados da mem??ria, resultado da ULA e sinais de controle
-- entre os estagios Memory Access e Write Back

library IEEE;
use IEEE.STD_LOGIC_1164.ALL;

entity reg_MEM_WB is
    Port ( 
        clk        : in  STD_LOGIC;
        reset      : in  STD_LOGIC;
        enable     : in  STD_LOGIC;  -- 0 = stall, 1 = enable
        
        -- Sinais de controle do estagio MEM
        reg_write_in   : in  STD_LOGIC;
        mem_to_reg_in  : in  STD_LOGIC;
        
        -- Dados do estagio MEM
        mem_read_data_in : in  STD_LOGIC_VECTOR(31 downto 0);  -- Dado lido da memoria
        alu_result_in    : in  STD_LOGIC_VECTOR(31 downto 0);  -- Resultado da ULA
        write_reg_in     : in  STD_LOGIC_VECTOR(4 downto 0);   -- Registrador destino
        
        -- Sinais de controle para o estagio WB
        reg_write_out  : out STD_LOGIC;
        mem_to_reg_out : out STD_LOGIC;
        
        -- Dados para o estagio WB
        mem_read_data_out: out STD_LOGIC_VECTOR(31 downto 0);
        alu_result_out   : out STD_LOGIC_VECTOR(31 downto 0);
        write_reg_out    : out STD_LOGIC_VECTOR(4 downto 0)
    );
end reg_MEM_WB;

architecture Behavioral of reg_MEM_WB is
begin
    
    process(clk, reset)
    begin
        if reset = '1' then
            -- Reset: zera todos os sinais
            reg_write_out     <= '0';
            mem_to_reg_out    <= '0';
            mem_read_data_out <= (others => '0');
            alu_result_out    <= (others => '0');
            write_reg_out     <= (others => '0');
            
        elsif rising_edge(clk) then
            if enable = '1' then
                -- Atualiza normalmente
                reg_write_out     <= reg_write_in;
            mem_to_reg_out    <= mem_to_reg_in;
            mem_read_data_out <= mem_read_data_in;
            alu_result_out    <= alu_result_in;
            write_reg_out     <= write_reg_in;
            end if;
        end if;
    end process;
    
end Behavioral;

