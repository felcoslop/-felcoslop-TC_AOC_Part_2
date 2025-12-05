-- Registrador de Pipeline ID/EX
-- Armazena sinais de controle, dados dos registradores e outros sinais
-- entre os estagios de Instruction Decode e Execute
-- Suporta flush (para load-use hazard - insere bolha/NOP)

library IEEE;
use IEEE.STD_LOGIC_1164.ALL;

entity reg_ID_EX is
    Port ( 
        clk        : in  STD_LOGIC;
        reset      : in  STD_LOGIC;
        enable     : in  STD_LOGIC;  -- 0 = stall, 1 = enable
        flush      : in  STD_LOGIC;  -- 1 = insere NOP (bolha para load-use ou branch)
        
        -- Entradas de controle do estagio ID
        reg_write_in   : in  STD_LOGIC;
        mem_to_reg_in  : in  STD_LOGIC;
        mem_read_in    : in  STD_LOGIC;
        mem_write_in   : in  STD_LOGIC;
        alu_src_in     : in  STD_LOGIC;
        alu_op_in      : in  STD_LOGIC_VECTOR(1 downto 0);
        branch_in      : in  STD_LOGIC;
        is_fp_op_in    : in  STD_LOGIC;
        fp_op_type_in  : in  STD_LOGIC_VECTOR(1 downto 0);
        
        -- Entradas de dados do estagio ID
        pc_plus4_in    : in  STD_LOGIC_VECTOR(31 downto 0);
        read_data1_in  : in  STD_LOGIC_VECTOR(31 downto 0);
        read_data2_in  : in  STD_LOGIC_VECTOR(31 downto 0);
        imediato_ext_in: in  STD_LOGIC_VECTOR(31 downto 0);
        rs_in          : in  STD_LOGIC_VECTOR(4 downto 0);
        rt_in          : in  STD_LOGIC_VECTOR(4 downto 0);
        rd_in          : in  STD_LOGIC_VECTOR(4 downto 0);
        funct_in       : in  STD_LOGIC_VECTOR(5 downto 0);
        
        -- Saidas de controle para o estagio EX
        reg_write_out  : out STD_LOGIC;
        mem_to_reg_out : out STD_LOGIC;
        mem_read_out   : out STD_LOGIC;
        mem_write_out  : out STD_LOGIC;
        alu_src_out    : out STD_LOGIC;
        alu_op_out     : out STD_LOGIC_VECTOR(1 downto 0);
        branch_out     : out STD_LOGIC;
        is_fp_op_out   : out STD_LOGIC;
        fp_op_type_out : out STD_LOGIC_VECTOR(1 downto 0);
        
        -- Saidas de dados para o estagio EX
        pc_plus4_out   : out STD_LOGIC_VECTOR(31 downto 0);
        read_data1_out : out STD_LOGIC_VECTOR(31 downto 0);
        read_data2_out : out STD_LOGIC_VECTOR(31 downto 0);
        imediato_ext_out: out STD_LOGIC_VECTOR(31 downto 0);
        rs_out         : out STD_LOGIC_VECTOR(4 downto 0);
        rt_out         : out STD_LOGIC_VECTOR(4 downto 0);
        rd_out         : out STD_LOGIC_VECTOR(4 downto 0);
        funct_out      : out STD_LOGIC_VECTOR(5 downto 0)
    );
end reg_ID_EX;

architecture Behavioral of reg_ID_EX is
begin
    
    process(clk, reset)
    begin
        if reset = '1' then
            -- Reset: zera todos os sinais
            reg_write_out   <= '0';
            mem_to_reg_out  <= '0';
            mem_read_out    <= '0';
            mem_write_out   <= '0';
            alu_src_out     <= '0';
            alu_op_out      <= "00";
            branch_out      <= '0';
            is_fp_op_out    <= '0';
            fp_op_type_out  <= "00";
            pc_plus4_out    <= (others => '0');
            read_data1_out  <= (others => '0');
            read_data2_out  <= (others => '0');
            imediato_ext_out<= (others => '0');
            rs_out          <= (others => '0');
            rt_out          <= (others => '0');
            rd_out          <= (others => '0');
            funct_out       <= (others => '0');
            
        elsif rising_edge(clk) then
            if enable = '1' then
                if flush = '1' then
                -- Flush: insere NOP (zera sinais de controle, mas mantem dados)
                -- NOP = nao escreve registrador, nao acessa memoria, nao faz branch
                reg_write_out   <= '0';
                mem_to_reg_out  <= '0';
                mem_read_out    <= '0';
                mem_write_out   <= '0';
                alu_src_out     <= '0';
                alu_op_out      <= "00";
                branch_out      <= '0';
                is_fp_op_out    <= '0';
                fp_op_type_out  <= "00";
                -- Dados podem manter (nao importa, pois controles estao desabilitados)
                
            else
                -- Atualiza normalmente
                reg_write_out   <= reg_write_in;
                mem_to_reg_out  <= mem_to_reg_in;
                mem_read_out    <= mem_read_in;
                mem_write_out   <= mem_write_in;
                alu_src_out     <= alu_src_in;
                alu_op_out      <= alu_op_in;
                branch_out      <= branch_in;
                is_fp_op_out    <= is_fp_op_in;
                fp_op_type_out  <= fp_op_type_in;
                pc_plus4_out    <= pc_plus4_in;
                read_data1_out  <= read_data1_in;
                read_data2_out  <= read_data2_in;
                imediato_ext_out<= imediato_ext_in;
                rs_out          <= rs_in;
                rt_out          <= rt_in;
                rd_out          <= rd_in;
                funct_out       <= funct_in;
                end if;
            end if;
        end if;
    end process;
    
end Behavioral;

