-- Cache de Dados - Mapeamento Direto com Write-Through
-- Especificações:
-- - 4K linhas (4096 linhas)
-- - Blocos de 4 palavras (16 bytes por bloco)
-- - Total: 16KB de dados
-- - Política de escrita: Write-Through com No-Write-Allocate

library IEEE;
use IEEE.STD_LOGIC_1164.ALL;
use IEEE.NUMERIC_STD.ALL;

entity cache_dados is
    Port ( 
        clk         : in  STD_LOGIC;
        reset       : in  STD_LOGIC;
        
        -- Interface com o processador (estágio MEM)
        mem_read    : in  STD_LOGIC;
        mem_write   : in  STD_LOGIC;
        endereco    : in  STD_LOGIC_VECTOR(31 downto 0);
        write_data  : in  STD_LOGIC_VECTOR(31 downto 0);
        read_data   : out STD_LOGIC_VECTOR(31 downto 0);
        
        -- Sinais de controle
        cache_hit   : out STD_LOGIC;
        cache_miss  : out STD_LOGIC;
        stall       : out STD_LOGIC;  -- Paralisa pipeline durante miss
        
        -- Interface com a memória principal (para misses e write-through)
        mem_endereco   : out STD_LOGIC_VECTOR(31 downto 0);
        mem_write_data : out STD_LOGIC_VECTOR(31 downto 0);
        mem_read_data  : in  STD_LOGIC_VECTOR(31 downto 0);
        mem_we         : out STD_LOGIC;
        mem_re         : out STD_LOGIC
    );
end cache_dados;

architecture Behavioral of cache_dados is
    
    -- Constantes de configuração
    constant NUM_LINHAS : integer := 4096;  -- 4K linhas
    constant PALAVRAS_POR_BLOCO : integer := 4;  -- 4 palavras por bloco
    constant BITS_INDICE : integer := 12;  -- log2(4096) = 12 bits
    constant BITS_TAG : integer := 16;     -- 32 - 12 - 4 = 16 bits
    
    -- Estruturas da cache
    type tag_array_type is array (0 to NUM_LINHAS-1) of STD_LOGIC_VECTOR(BITS_TAG-1 downto 0);
    type bloco_type is array (0 to PALAVRAS_POR_BLOCO-1) of STD_LOGIC_VECTOR(31 downto 0);
    type data_array_type is array (0 to NUM_LINHAS-1) of bloco_type;
    type valid_array_type is array (0 to NUM_LINHAS-1) of STD_LOGIC;
    
    signal tag_array : tag_array_type := (others => (others => '0'));
    signal data_array : data_array_type := (others => (others => (others => '0')));
    signal valid_array : valid_array_type := (others => '0');
    
    -- Sinais internos
    signal tag : STD_LOGIC_VECTOR(BITS_TAG-1 downto 0);
    signal indice : integer range 0 to NUM_LINHAS-1;
    signal offset_bloco : integer range 0 to PALAVRAS_POR_BLOCO-1;
    
    signal hit : STD_LOGIC;
    signal miss : STD_LOGIC;
    
    -- Máquina de estados para tratamento de miss
    type state_type is (IDLE, FETCH_BLOCK, WAIT_MEM, UPDATE_CACHE);
    signal state : state_type := IDLE;
    signal palavra_count : integer range 0 to PALAVRAS_POR_BLOCO-1 := 0;
    signal bloco_temp : bloco_type := (others => (others => '0'));
    signal endereco_base : STD_LOGIC_VECTOR(31 downto 0) := (others => '0');
    
begin
    
    -- ========== DECODIFICAÇÃO DO ENDEREÇO ==========
    -- Bits 31-16: Tag (16 bits)
    -- Bits 15-4:  Índice (12 bits = 4096 linhas)
    -- Bits 3-2:   Offset do bloco (2 bits = 4 palavras)
    -- Bits 1-0:   Offset do byte (ignorado, acessamos palavras)
    
    tag <= endereco(31 downto 16);
    indice <= to_integer(unsigned(endereco(15 downto 4)));
    offset_bloco <= to_integer(unsigned(endereco(3 downto 2)));
    
    -- ========== LÓGICA DE HIT/MISS ==========
    
    process(valid_array, tag_array, tag, indice, mem_read, mem_write)
    begin
        -- Hit: válido E tag bate
        if (valid_array(indice) = '1') and (tag_array(indice) = tag) then
            hit <= '1';
            miss <= '0';
        else
            hit <= '0';
            -- Miss apenas se está tentando acessar (read ou write)
            if (mem_read = '1' or mem_write = '1') then
                miss <= '1';
            else
                miss <= '0';
            end if;
        end if;
    end process;
    
    cache_hit <= hit;
    cache_miss <= miss;
    
    -- ========== LÓGICA DE LEITURA (LW) ==========
    
    process(mem_read, hit, data_array, indice, offset_bloco, state)
    begin
        if mem_read = '1' then
            if hit = '1' and state = IDLE then
                -- Cache HIT: retorna dado da cache
                read_data <= data_array(indice)(offset_bloco);
            else
                -- Cache MISS ou aguardando: retorna zero
                read_data <= (others => '0');
            end if;
        else
            read_data <= (others => '0');
        end if;
    end process;
    
    -- ========== LÓGICA DE ESCRITA (SW - Write-Through) ==========
    
    -- Write-Through: sempre escreve na memória principal
    mem_we <= mem_write;
    mem_endereco <= endereco;
    mem_write_data <= write_data;
    
    -- Se for hit na cache, atualiza a cache também
    process(clk)
    begin
        if rising_edge(clk) then
            if mem_write = '1' and hit = '1' and state = IDLE then
                -- Write HIT: atualiza cache (Write-Through já escreveu na memória)
                data_array(indice)(offset_bloco) <= write_data;
            end if;
        end if;
    end process;
    
    -- ========== MÁQUINA DE ESTADOS PARA CACHE MISS (LW) ==========
    
    process(clk, reset)
    begin
        if reset = '1' then
            state <= IDLE;
            palavra_count <= 0;
            stall <= '0';
            mem_re <= '0';
            valid_array <= (others => '0');
            
        elsif rising_edge(clk) then
            case state is
                
                when IDLE =>
                    stall <= '0';
                    mem_re <= '0';
                    
                    -- Detecta cache MISS em leitura
                    if mem_read = '1' and miss = '1' then
                        state <= FETCH_BLOCK;
                        stall <= '1';  -- Paralisa pipeline
                        palavra_count <= 0;
                        -- Calcula endereço base do bloco (zera bits 3-2)
                        endereco_base <= endereco(31 downto 4) & "0000";
                    end if;
                
                when FETCH_BLOCK =>
                    -- Busca bloco completo da memória principal
                    -- Endereço = endereco_base + (palavra_count * 4)
                    mem_endereco <= std_logic_vector(unsigned(endereco_base) + 
                                                     to_unsigned(palavra_count * 4, 32));
                    mem_re <= '1';
                    state <= WAIT_MEM;
                
                when WAIT_MEM =>
                    -- Aguarda 1 ciclo para memória responder
                    mem_re <= '0';
                    -- Armazena palavra lida no bloco temporário
                    bloco_temp(palavra_count) <= mem_read_data;
                    
                    if palavra_count < PALAVRAS_POR_BLOCO-1 then
                        palavra_count <= palavra_count + 1;
                        state <= FETCH_BLOCK;  -- Busca próxima palavra
                    else
                        state <= UPDATE_CACHE;  -- Terminou de buscar bloco
                    end if;
                
                when UPDATE_CACHE =>
                    -- Atualiza cache com o bloco completo
                    data_array(indice) <= bloco_temp;
                    tag_array(indice) <= tag;
                    valid_array(indice) <= '1';
                    
                    stall <= '0';  -- Libera pipeline
                    state <= IDLE;
                    
            end case;
        end if;
    end process;
    
end Behavioral;

