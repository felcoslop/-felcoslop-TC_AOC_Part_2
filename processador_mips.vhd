-- Processador MIPS Pipeline com 5 Est??gios e Cache
-- Parte 2: Arquitetura Pipeline (IF, ID, EX, MEM, WB)
-- Inclui: Hazard Unit (Forwarding, Stall, Flush) e Cache de Dados

library IEEE;
use IEEE.STD_LOGIC_1164.ALL;
use IEEE.NUMERIC_STD.ALL;

entity processador_mips is
    Port (
        clk   : in STD_LOGIC;
        reset : in STD_LOGIC
    );
end processador_mips;

architecture Behavioral of processador_mips is
    
    -- ========== DECLARACAO DE COMPONENTES ==========
    
    -- Registradores de Pipeline
    component reg_IF_ID is
        Port ( 
            clk, reset, enable, flush : in STD_LOGIC;
            pc_plus4_in, instrucao_in : in STD_LOGIC_VECTOR(31 downto 0);
            pc_plus4_out, instrucao_out : out STD_LOGIC_VECTOR(31 downto 0)
        );
    end component;
    
    component reg_ID_EX is
        Port ( 
            clk, reset, enable, flush : in STD_LOGIC;
            reg_write_in, mem_to_reg_in, mem_read_in, mem_write_in : in STD_LOGIC;
            alu_src_in, branch_in, is_fp_op_in : in STD_LOGIC;
            alu_op_in, fp_op_type_in : in STD_LOGIC_VECTOR(1 downto 0);
            pc_plus4_in, read_data1_in, read_data2_in, imediato_ext_in : in STD_LOGIC_VECTOR(31 downto 0);
            rs_in, rt_in, rd_in : in STD_LOGIC_VECTOR(4 downto 0);
            funct_in : in STD_LOGIC_VECTOR(5 downto 0);
            reg_write_out, mem_to_reg_out, mem_read_out, mem_write_out : out STD_LOGIC;
            alu_src_out, branch_out, is_fp_op_out : out STD_LOGIC;
            alu_op_out, fp_op_type_out : out STD_LOGIC_VECTOR(1 downto 0);
            pc_plus4_out, read_data1_out, read_data2_out, imediato_ext_out : out STD_LOGIC_VECTOR(31 downto 0);
            rs_out, rt_out, rd_out : out STD_LOGIC_VECTOR(4 downto 0);
            funct_out : out STD_LOGIC_VECTOR(5 downto 0)
        );
    end component;
    
    component reg_EX_MEM is
        Port ( 
            clk, reset, enable : in STD_LOGIC;
            reg_write_in, mem_to_reg_in, mem_read_in, mem_write_in, branch_in : in STD_LOGIC;
            branch_target_in, alu_result_in, write_data_in : in STD_LOGIC_VECTOR(31 downto 0);
            alu_zero_in : in STD_LOGIC;
            write_reg_in : in STD_LOGIC_VECTOR(4 downto 0);
            reg_write_out, mem_to_reg_out, mem_read_out, mem_write_out, branch_out : out STD_LOGIC;
            branch_target_out, alu_result_out, write_data_out : out STD_LOGIC_VECTOR(31 downto 0);
            alu_zero_out : out STD_LOGIC;
            write_reg_out : out STD_LOGIC_VECTOR(4 downto 0)
        );
    end component;
    
    component reg_MEM_WB is
        Port ( 
            clk, reset, enable : in STD_LOGIC;
            reg_write_in, mem_to_reg_in : in STD_LOGIC;
            mem_read_data_in, alu_result_in : in STD_LOGIC_VECTOR(31 downto 0);
            write_reg_in : in STD_LOGIC_VECTOR(4 downto 0);
            reg_write_out, mem_to_reg_out : out STD_LOGIC;
            mem_read_data_out, alu_result_out : out STD_LOGIC_VECTOR(31 downto 0);
            write_reg_out : out STD_LOGIC_VECTOR(4 downto 0)
        );
    end component;
    
    -- Hazard Unit
    component hazard_unit is
        Port ( 
            rs_ID, rt_ID, rd_EX : in STD_LOGIC_VECTOR(4 downto 0);
            mem_read_EX : in STD_LOGIC;
            branch_EX, alu_zero_EX : in STD_LOGIC;
            stall_IF, stall_ID, flush_ID, flush_EX : out STD_LOGIC;
            branch_taken : out STD_LOGIC
        );
    end component;

    -- Forwarding Unit
    component forwarding_unit is
        Port ( 
            rs_ID, rt_ID, rd_EX, rd_MEM : in STD_LOGIC_VECTOR(4 downto 0);
            reg_write_EX, reg_write_MEM : in STD_LOGIC;
            forward_A, forward_B : out STD_LOGIC_VECTOR(1 downto 0)
        );
    end component;

    -- Cache de Dados
    component cache_dados is
        Port ( 
            clk, reset : in STD_LOGIC;
            mem_read, mem_write : in STD_LOGIC;
            endereco, write_data : in STD_LOGIC_VECTOR(31 downto 0);
            read_data : out STD_LOGIC_VECTOR(31 downto 0);
            cache_hit, cache_miss, stall : out STD_LOGIC;
            mem_endereco, mem_write_data : out STD_LOGIC_VECTOR(31 downto 0);
            mem_read_data : in STD_LOGIC_VECTOR(31 downto 0);
            mem_we, mem_re : out STD_LOGIC
        );
    end component;
    
    -- Componentes originais
    component memoria_instrucoes is
        Port ( endereco : in STD_LOGIC_VECTOR(31 downto 0);
               instrucao : out STD_LOGIC_VECTOR(31 downto 0) );
    end component;
    
    component unidade_controle is
        Port ( opcode, funct : in STD_LOGIC_VECTOR(5 downto 0);
               reg_dst, alu_src, mem_to_reg, reg_write, mem_read, mem_write, branch : out STD_LOGIC;
               alu_op : out STD_LOGIC_VECTOR(1 downto 0);
               is_fp_op : out STD_LOGIC;
               fp_op_type : out STD_LOGIC_VECTOR(1 downto 0) );
    end component;
    
    component banco_registradores is
        Port ( clk, reset, reg_write : in STD_LOGIC;
               read_reg1, read_reg2, write_reg : in STD_LOGIC_VECTOR(4 downto 0);
               write_data : in STD_LOGIC_VECTOR(31 downto 0);
               read_data1, read_data2 : out STD_LOGIC_VECTOR(31 downto 0) );
    end component;
    
    component ula_inteiros is
        Port ( operando_a, operando_b : in STD_LOGIC_VECTOR(31 downto 0);
               controle : in STD_LOGIC_VECTOR(3 downto 0);
               resultado : out STD_LOGIC_VECTOR(31 downto 0);
               zero : out STD_LOGIC );
    end component;
    
    component ula_control is
        Port ( alu_op : in STD_LOGIC_VECTOR(1 downto 0);
               funct : in STD_LOGIC_VECTOR(5 downto 0);
               controle : out STD_LOGIC_VECTOR(3 downto 0) );
    end component;
    
    component fpu_adder is
        Port ( operando_a, operando_b : in STD_LOGIC_VECTOR(31 downto 0);
               resultado : out STD_LOGIC_VECTOR(31 downto 0) );
    end component;
    
    component fpu_subtractor is
        Port ( operando_a, operando_b : in STD_LOGIC_VECTOR(31 downto 0);
               resultado : out STD_LOGIC_VECTOR(31 downto 0) );
    end component;
    
    component fpu_multiplier is
        Port ( operando_a, operando_b : in STD_LOGIC_VECTOR(31 downto 0);
               resultado : out STD_LOGIC_VECTOR(31 downto 0) );
    end component;
    
    component memoria_dados is
        Port ( clk, mem_write, mem_read : in STD_LOGIC;
               endereco, write_data : in STD_LOGIC_VECTOR(31 downto 0);
               read_data : out STD_LOGIC_VECTOR(31 downto 0) );
    end component;
    
    -- ========== SINAIS DO PIPELINE ==========
    
    -- Program Counter
    signal pc, pc_next, pc_plus4_IF : STD_LOGIC_VECTOR(31 downto 0) := (others => '0');
    signal pc_enable : STD_LOGIC;
    
    -- Est??gio IF
    signal instrucao_IF : STD_LOGIC_VECTOR(31 downto 0);
    
    -- Registrador IF/ID
    signal pc_plus4_ID, instrucao_ID : STD_LOGIC_VECTOR(31 downto 0);
    signal enable_IF_ID, flush_IF_ID : STD_LOGIC;
    
    -- Est??gio ID
    signal opcode_ID, funct_ID : STD_LOGIC_VECTOR(5 downto 0);
    signal rs_ID, rt_ID, rd_ID : STD_LOGIC_VECTOR(4 downto 0);
    signal imediato_ID : STD_LOGIC_VECTOR(15 downto 0);
    signal imediato_ext_ID : STD_LOGIC_VECTOR(31 downto 0);
    signal reg_dst_ID, alu_src_ID, mem_to_reg_ID, reg_write_ID : STD_LOGIC;
    signal mem_read_ID, mem_write_ID, branch_ID, is_fp_op_ID : STD_LOGIC;
    signal alu_op_ID, fp_op_type_ID : STD_LOGIC_VECTOR(1 downto 0);
    signal read_data1_ID, read_data2_ID : STD_LOGIC_VECTOR(31 downto 0);
    
    -- Registrador ID/EX
    signal pc_plus4_EX, read_data1_EX, read_data2_EX, imediato_ext_EX : STD_LOGIC_VECTOR(31 downto 0);
    signal rs_EX, rt_EX, rd_EX : STD_LOGIC_VECTOR(4 downto 0);
    signal funct_EX : STD_LOGIC_VECTOR(5 downto 0);
    signal reg_write_EX, mem_to_reg_EX, mem_read_EX, mem_write_EX : STD_LOGIC;
    signal alu_src_EX, branch_EX, is_fp_op_EX : STD_LOGIC;
    signal alu_op_EX, fp_op_type_EX : STD_LOGIC_VECTOR(1 downto 0);
    signal flush_ID_EX : STD_LOGIC;
    
    -- Est??gio EX
    signal ula_operando_a, ula_operando_b : STD_LOGIC_VECTOR(31 downto 0);
    signal ula_controle_EX : STD_LOGIC_VECTOR(3 downto 0);
    signal ula_resultado_EX, fpu_resultado_EX, resultado_final_EX : STD_LOGIC_VECTOR(31 downto 0);
    signal ula_zero_EX : STD_LOGIC;
    signal branch_offset_EX, branch_target_EX : STD_LOGIC_VECTOR(31 downto 0);
    signal write_reg_EX : STD_LOGIC_VECTOR(4 downto 0);
    signal fpu_add_result, fpu_sub_result, fpu_mul_result : STD_LOGIC_VECTOR(31 downto 0);
    signal forward_A, forward_B : STD_LOGIC_VECTOR(1 downto 0);
    signal forwarded_A, forwarded_B : STD_LOGIC_VECTOR(31 downto 0);
    
    -- Registrador EX/MEM
    signal branch_target_MEM, alu_result_MEM, write_data_MEM : STD_LOGIC_VECTOR(31 downto 0);
    signal alu_zero_MEM : STD_LOGIC;
    signal write_reg_MEM : STD_LOGIC_VECTOR(4 downto 0);
    signal reg_write_MEM, mem_to_reg_MEM, mem_read_MEM, mem_write_MEM, branch_MEM : STD_LOGIC;
    
    -- Est??gio MEM
    signal mem_read_data_MEM : STD_LOGIC_VECTOR(31 downto 0);
    
    -- Registrador MEM/WB
    signal mem_read_data_WB, alu_result_WB : STD_LOGIC_VECTOR(31 downto 0);
    signal write_reg_WB : STD_LOGIC_VECTOR(4 downto 0);
    signal reg_write_WB, mem_to_reg_WB : STD_LOGIC;
    
    -- Est??gio WB
    signal write_data_WB : STD_LOGIC_VECTOR(31 downto 0);
    
    -- Hazard signals
    signal stall_IF, stall_ID, flush_ID, flush_EX, branch_taken : STD_LOGIC;
    
    -- Cache signals
    signal cache_hit, cache_miss, stall_mem : STD_LOGIC;
    signal mem_ram_addr, mem_ram_wdata, mem_ram_rdata : STD_LOGIC_VECTOR(31 downto 0);
    signal mem_ram_we, mem_ram_re : STD_LOGIC;
    
    -- Global Stall (Hazard OR Cache Miss)
    signal global_stall : STD_LOGIC;

    -- Sinais combinados para Port Map (GHDL fix)
    signal flush_ID_EX_combined : STD_LOGIC;
    signal enable_pipeline : STD_LOGIC;

begin
    
    -- Global Stall Logic
    global_stall <= stall_mem; -- Se cache der miss, para tudo
    
    -- Atribui????o dos sinais combinados
    flush_ID_EX_combined <= flush_EX or global_stall;
    enable_pipeline <= not global_stall;
    
    -- ========== ESTAGIO IF: INSTRUCTION FETCH ==========
    
    -- Program Counter
    pc_enable <= (not stall_IF) and (not global_stall);
    
    process(clk, reset)
    begin
        if reset = '1' then
            pc <= (others => '0');
        elsif rising_edge(clk) then
            if pc_enable = '1' then
                pc <= pc_next;
            end if;
        end if;
    end process;
    
    -- PC + 4
    pc_plus4_IF <= std_logic_vector(unsigned(pc) + 4);
    
    -- Mem??ria de Instru????es
    MEM_INST : memoria_instrucoes
        port map (endereco => pc, instrucao => instrucao_IF);
    
    -- MUX do PC: branch ou PC+4
    pc_next <= branch_target_MEM when branch_taken = '1' else pc_plus4_IF;
    
    -- Registrador IF/ID
    enable_IF_ID <= (not stall_ID) and (not global_stall);
    
    REG_IFID : reg_IF_ID
        port map (
            clk => clk, reset => reset,
            enable => enable_IF_ID, flush => flush_ID,
            pc_plus4_in => pc_plus4_IF, instrucao_in => instrucao_IF,
            pc_plus4_out => pc_plus4_ID, instrucao_out => instrucao_ID
        );
    
    -- ========== ESTAGIO ID: INSTRUCTION DECODE ==========
    
    -- Decodifica????o da instru????o
    opcode_ID <= instrucao_ID(31 downto 26);
    rs_ID     <= instrucao_ID(25 downto 21);
    rt_ID     <= instrucao_ID(20 downto 16);
    rd_ID     <= instrucao_ID(15 downto 11);
    funct_ID  <= instrucao_ID(5 downto 0);
    imediato_ID <= instrucao_ID(15 downto 0);
    
    -- Extens??o de sinal do imediato
    imediato_ext_ID <= std_logic_vector(resize(signed(imediato_ID), 32));
    
    -- Unidade de Controle
    CTRL : unidade_controle
        port map (
            opcode => opcode_ID, funct => funct_ID,
            reg_dst => reg_dst_ID, alu_src => alu_src_ID,
            mem_to_reg => mem_to_reg_ID, reg_write => reg_write_ID,
            mem_read => mem_read_ID, mem_write => mem_write_ID,
            branch => branch_ID, alu_op => alu_op_ID,
            is_fp_op => is_fp_op_ID, fp_op_type => fp_op_type_ID
        );
    
    -- Banco de Registradores
    BANCO_REG : banco_registradores
        port map (
            clk => clk, reset => reset,
            reg_write => reg_write_WB,
            read_reg1 => rs_ID, read_reg2 => rt_ID,
            write_reg => write_reg_WB, write_data => write_data_WB,
            read_data1 => read_data1_ID, read_data2 => read_data2_ID
        );
    
    -- Registrador ID/EX
    REG_IDEX : reg_ID_EX
        port map (
            clk => clk, reset => reset, enable => enable_pipeline, flush => flush_ID_EX_combined, -- Flush se stall global
            reg_write_in => reg_write_ID, mem_to_reg_in => mem_to_reg_ID,
            mem_read_in => mem_read_ID, mem_write_in => mem_write_ID,
            alu_src_in => alu_src_ID, branch_in => branch_ID,
            is_fp_op_in => is_fp_op_ID,
            alu_op_in => alu_op_ID, fp_op_type_in => fp_op_type_ID,
            pc_plus4_in => pc_plus4_ID,
            read_data1_in => read_data1_ID, read_data2_in => read_data2_ID,
            imediato_ext_in => imediato_ext_ID,
            rs_in => rs_ID, rt_in => rt_ID, rd_in => rd_ID, funct_in => funct_ID,
            reg_write_out => reg_write_EX, mem_to_reg_out => mem_to_reg_EX,
            mem_read_out => mem_read_EX, mem_write_out => mem_write_EX,
            alu_src_out => alu_src_EX, branch_out => branch_EX,
            is_fp_op_out => is_fp_op_EX,
            alu_op_out => alu_op_EX, fp_op_type_out => fp_op_type_EX,
            pc_plus4_out => pc_plus4_EX,
            read_data1_out => read_data1_EX, read_data2_out => read_data2_EX,
            imediato_ext_out => imediato_ext_EX,
            rs_out => rs_EX, rt_out => rt_EX, rd_out => rd_EX, funct_out => funct_EX
        );
    
    -- ========== ESTAGIO EX: EXECUTE ==========
    
    -- Hazard Unit
    -- Hazard Unit
    HAZARD : hazard_unit
        port map (
            rs_ID => rs_ID, rt_ID => rt_ID,
            rd_EX => write_reg_EX, 
            mem_read_EX => mem_read_EX,
            branch_EX => branch_EX, alu_zero_EX => ula_zero_EX,
            stall_IF => stall_IF, stall_ID => stall_ID,
            flush_ID => flush_ID, flush_EX => flush_EX,
            branch_taken => branch_taken
        );

    -- Forwarding Unit
    FORWARD : forwarding_unit
        port map (
            rs_ID => rs_EX, 
            rt_ID => rt_EX,
            rd_EX => write_reg_MEM, 
            reg_write_EX => reg_write_MEM,
            rd_MEM => write_reg_WB, 
            reg_write_MEM => reg_write_WB,
            forward_A => forward_A, 
            forward_B => forward_B
        );
    
    -- MUX de Forwarding para operando A
    -- MUX de Forwarding para operando A
    -- "10": Forward de MEM (alu_result_MEM)
    -- "01": Forward de WB (write_data_WB)
    forwarded_A <= alu_result_MEM when forward_A = "10" else
                   write_data_WB  when forward_A = "01" else
                   read_data1_EX;
    
    -- MUX de Forwarding para operando B
    -- MUX de Forwarding para operando B
    forwarded_B <= alu_result_MEM when forward_B = "10" else
                   write_data_WB  when forward_B = "01" else
                   read_data2_EX;
    
    -- MUX: segundo operando (registrador ou imediato)
    ula_operando_a <= forwarded_A;
    ula_operando_b <= forwarded_B when alu_src_EX = '0' else imediato_ext_EX;
    
    -- Controle da ULA
    ULA_CTRL : ula_control
        port map (alu_op => alu_op_EX, funct => funct_EX, controle => ula_controle_EX);
    
    -- ULA de Inteiros
    ULA : ula_inteiros
        port map (
            operando_a => ula_operando_a, operando_b => ula_operando_b,
            controle => ula_controle_EX,
            resultado => ula_resultado_EX, zero => ula_zero_EX
        );
    
    -- FPU
    FPU_ADD : fpu_adder
        port map (
            operando_a => forwarded_A,
            operando_b => forwarded_B,
            resultado => fpu_add_result
        );
    
    FPU_SUB : fpu_subtractor
        port map (
            operando_a => forwarded_A,
            operando_b => forwarded_B,
            resultado => fpu_sub_result
        );
    
    FPU_MUL : fpu_multiplier
        port map (
            operando_a => forwarded_A,
            operando_b => forwarded_B,
            resultado => fpu_mul_result
        );
    
    -- MUX: seleciona resultado da FPU
    fpu_resultado_EX <= fpu_add_result when fp_op_type_EX = "00" else
                        fpu_sub_result when fp_op_type_EX = "01" else
                        fpu_mul_result;
    
    -- MUX: resultado final (ULA ou FPU)
    resultado_final_EX <= fpu_resultado_EX when is_fp_op_EX = '1' else ula_resultado_EX;
    
    -- Branch target
    branch_offset_EX <= std_logic_vector(shift_left(unsigned(imediato_ext_EX), 2));
    branch_target_EX <= std_logic_vector(unsigned(pc_plus4_EX) + unsigned(branch_offset_EX));
    
    -- MUX: registrador destino (rt ou rd)
    write_reg_EX <= rt_EX when alu_src_EX = '1' else rd_EX;
    
    -- Registrador EX/MEM
    REG_EXMEM : reg_EX_MEM
        port map (
            clk => clk, reset => reset, enable => enable_pipeline, -- Stall se global stall
            reg_write_in => reg_write_EX, mem_to_reg_in => mem_to_reg_EX,
            mem_read_in => mem_read_EX, mem_write_in => mem_write_EX,
            branch_in => branch_EX,
            branch_target_in => branch_target_EX,
            alu_zero_in => ula_zero_EX,
            alu_result_in => resultado_final_EX,
            write_data_in => forwarded_B,
            write_reg_in => write_reg_EX,
            reg_write_out => reg_write_MEM, mem_to_reg_out => mem_to_reg_MEM,
            mem_read_out => mem_read_MEM, mem_write_out => mem_write_MEM,
            branch_out => branch_MEM,
            branch_target_out => branch_target_MEM,
            alu_zero_out => alu_zero_MEM,
            alu_result_out => alu_result_MEM,
            write_data_out => write_data_MEM,
            write_reg_out => write_reg_MEM
        );
    
    -- ========== ESTAGIO MEM: MEMORY ACCESS ==========
    
    -- Mem??ria de Dados (sem cache por enquanto)
    -- Cache de Dados
    CACHE : cache_dados
        port map (
            clk => clk, reset => reset,
            mem_read => mem_read_MEM, mem_write => mem_write_MEM,
            endereco => alu_result_MEM, write_data => write_data_MEM,
            read_data => mem_read_data_MEM,
            cache_hit => cache_hit, cache_miss => cache_miss, stall => stall_mem,
            mem_endereco => mem_ram_addr, mem_write_data => mem_ram_wdata,
            mem_read_data => mem_ram_rdata,
            mem_we => mem_ram_we, mem_re => mem_ram_re
        );

    -- Mem??ria de Dados (conectada ?? Cache)
    MEM_DATA : memoria_dados
        port map (
            clk => clk,
            mem_write => mem_ram_we, mem_read => mem_ram_re,
            endereco => mem_ram_addr, write_data => mem_ram_wdata,
            read_data => mem_ram_rdata
        );
    
    -- Registrador MEM/WB
    REG_MEMWB : reg_MEM_WB
        port map (
            clk => clk, reset => reset, enable => enable_pipeline, -- Stall se global stall
            reg_write_in => reg_write_MEM, mem_to_reg_in => mem_to_reg_MEM,
            mem_read_data_in => mem_read_data_MEM,
            alu_result_in => alu_result_MEM,
            write_reg_in => write_reg_MEM,
            reg_write_out => reg_write_WB, mem_to_reg_out => mem_to_reg_WB,
            mem_read_data_out => mem_read_data_WB,
            alu_result_out => alu_result_WB,
            write_reg_out => write_reg_WB
        );
    
    -- ========== ESTAGIO WB: WRITE BACK ==========
    
    -- MUX: dado a escrever (mem??ria ou ULA)
    write_data_WB <= mem_read_data_WB when mem_to_reg_WB = '1' else alu_result_WB;
    
end Behavioral;
