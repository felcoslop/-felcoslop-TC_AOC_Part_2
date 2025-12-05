library IEEE;
use IEEE.STD_LOGIC_1164.ALL;
use IEEE.NUMERIC_STD.ALL;

entity forwarding_unit is
    Port ( 
        rs_ID          : in  STD_LOGIC_VECTOR(4 downto 0);
        rt_ID          : in  STD_LOGIC_VECTOR(4 downto 0);
        rd_EX          : in  STD_LOGIC_VECTOR(4 downto 0);
        reg_write_EX   : in  STD_LOGIC;
        rd_MEM         : in  STD_LOGIC_VECTOR(4 downto 0);
        reg_write_MEM  : in  STD_LOGIC;
        forward_A      : out STD_LOGIC_VECTOR(1 downto 0);
        forward_B      : out STD_LOGIC_VECTOR(1 downto 0)
    );
end forwarding_unit;

architecture Behavioral of forwarding_unit is
begin
    -- Forward para operando A (rs)
    process(rs_ID, rd_EX, reg_write_EX, rd_MEM, reg_write_MEM)
    begin
        -- Padr??o: sem forwarding
        forward_A <= "00";
        
        -- EX Hazard
        if (reg_write_EX = '1') and (unsigned(rd_EX) /= 0) and (rd_EX = rs_ID) then
            forward_A <= "10";
            
        -- MEM Hazard
        elsif (reg_write_MEM = '1') and (unsigned(rd_MEM) /= 0) and (rd_MEM = rs_ID) then
            forward_A <= "01";
        end if;
    end process;
    
    -- Forward para operando B (rt)
    process(rt_ID, rd_EX, reg_write_EX, rd_MEM, reg_write_MEM)
    begin
        -- Padr??o: sem forwarding
        forward_B <= "00";
        
        -- EX Hazard
        if (reg_write_EX = '1') and (unsigned(rd_EX) /= 0) and (rd_EX = rt_ID) then
            forward_B <= "10";
            
        -- MEM Hazard
        elsif (reg_write_MEM = '1') and (unsigned(rd_MEM) /= 0) and (rd_MEM = rt_ID) then
            forward_B <= "01";
        end if;
    end process;
end Behavioral;
