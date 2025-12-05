library IEEE;
use IEEE.STD_LOGIC_1164.ALL;
use IEEE.NUMERIC_STD.ALL;

entity hazard_unit is
    Port ( 
        -- Sinais do est??gio ID
        rs_ID          : in  STD_LOGIC_VECTOR(4 downto 0);
        rt_ID          : in  STD_LOGIC_VECTOR(4 downto 0);
        
        -- Sinais do est??gio EX
        rd_EX          : in  STD_LOGIC_VECTOR(4 downto 0);
        mem_read_EX    : in  STD_LOGIC;
        
        -- Sinais de controle de branch
        branch_EX      : in  STD_LOGIC;
        alu_zero_EX    : in  STD_LOGIC;
        
        -- Sa??das de controle de Stall
        stall_IF       : out STD_LOGIC;
        stall_ID       : out STD_LOGIC;
        
        -- Sa??das de controle de Flush
        flush_ID       : out STD_LOGIC;
        flush_EX       : out STD_LOGIC;
        
        -- Sinal de branch tomado
        branch_taken   : out STD_LOGIC
    );
end hazard_unit;

architecture Behavioral of hazard_unit is
    
    signal load_use_hazard : STD_LOGIC;
    signal branch_taken_internal : STD_LOGIC;
    
begin
    
    -- ========== LOAD-USE HAZARD DETECTION (Stall) ==========
    process(mem_read_EX, rd_EX, rs_ID, rt_ID)
    begin
        load_use_hazard <= '0';
        
        if (mem_read_EX = '1') then
            if not is_x(rd_EX) and not is_x(rs_ID) and not is_x(rt_ID) then
                if (unsigned(rd_EX) = unsigned(rs_ID)) or (unsigned(rd_EX) = unsigned(rt_ID)) then
                    load_use_hazard <= '1';
                end if;
            end if;
        end if;
    end process;
    
    stall_IF <= load_use_hazard;
    stall_ID <= load_use_hazard;
    
    -- ========== CONTROL HAZARD (Branch) ==========
    branch_taken_internal <= branch_EX and alu_zero_EX;
    branch_taken <= branch_taken_internal;
    
    flush_ID <= branch_taken_internal;
    flush_EX <= branch_taken_internal or load_use_hazard;
    
end Behavioral;

