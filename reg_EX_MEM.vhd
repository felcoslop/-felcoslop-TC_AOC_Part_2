-- Registrador de Pipeline EX/MEM
-- Armazena resultado da ULA, flag zero, sinais de controle e dados
-- entre os estagios Execute e Memory Access

library IEEE;
use IEEE.STD_LOGIC_1164.ALL;

entity reg_EX_MEM is
    Port ( 
        clk        : in  STD_LOGIC;
        reset      : in  STD_LOGIC;
        enable     : in  STD_LOGIC;  -- 0 = stall, 1 = enable
        
        -- Sinais de controle do estagio EX
        reg_write_in   : in  STD_LOGIC;
        mem_to_reg_in  : in  STD_LOGIC;
        mem_read_in    : in  STD_LOGIC;
        mem_write_in   : in  STD_LOGIC;
        branch_in      : in  STD_LOGIC;
        
        -- Dados do estagio EX
        branch_target_in : in  STD_LOGIC_VECTOR(31 downto 0);
        alu_zero_in      : in  STD_LOGIC;
        alu_result_in    : in  STD_LOGIC_VECTOR(31 downto 0);
        write_data_in    : in  STD_LOGIC_VECTOR(31 downto 0);  -- Para SW (read_data2)
        write_reg_in     : in  STD_LOGIC_VECTOR(4 downto 0);   -- Registrador destino
        
        -- Sinais de controle para o estagio MEM
        reg_write_out  : out STD_LOGIC;
        mem_to_reg_out : out STD_LOGIC;
        mem_read_out   : out STD_LOGIC;
        mem_write_out  : out STD_LOGIC;
        branch_out     : out STD_LOGIC;
        
        -- Dados para o estagio MEM
        branch_target_out: out STD_LOGIC_VECTOR(31 downto 0);
        alu_zero_out     : out STD_LOGIC;
        alu_result_out   : out STD_LOGIC_VECTOR(31 downto 0);
        write_data_out   : out STD_LOGIC_VECTOR(31 downto 0);
        write_reg_out    : out STD_LOGIC_VECTOR(4 downto 0)
    );
end reg_EX_MEM;

architecture Behavioral of reg_EX_MEM is
begin
    
    process(clk, reset)
    begin
        if reset = '1' then
            -- Reset: zera todos os sinais
            reg_write_out     <= '0';
            mem_to_reg_out    <= '0';
            mem_read_out      <= '0';
            mem_write_out     <= '0';
            branch_out        <= '0';
            branch_target_out <= (others => '0');
            alu_zero_out      <= '0';
            alu_result_out    <= (others => '0');
            write_data_out    <= (others => '0');
            write_reg_out     <= (others => '0');
            
        elsif rising_edge(clk) then
            if enable = '1' then
                -- Atualiza normalmente
                reg_write_out     <= reg_write_in;
            mem_to_reg_out    <= mem_to_reg_in;
            mem_read_out      <= mem_read_in;
            mem_write_out     <= mem_write_in;
            branch_out        <= branch_in;
            branch_target_out <= branch_target_in;
            alu_zero_out      <= alu_zero_in;
            alu_result_out    <= alu_result_in;
            write_data_out    <= write_data_in;
            write_reg_out     <= write_reg_in;
            end if;
        end if;
    end process;
    
end Behavioral;

