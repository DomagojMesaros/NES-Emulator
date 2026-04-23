--parser for 6502 assembly which I am making

assembler = {}

local asmMap = {

    -- ======================
    -- LOAD
    -- ======================
    LDA = { imm = 0xA9, zp = 0xA5, abs = 0xAD },
    LDX = { imm = 0xA2, zp = 0xA6, abs = 0xAE },
    LDY = { imm = 0xA0, zp = 0xA4, abs = 0xAC },

    -- ======================
    -- STORE
    -- ======================
    STA = { zp = 0x85, abs = 0x8D },
    STX = { zp = 0x86, abs = 0x8E },
    STY = { zp = 0x84, abs = 0x8C },

    -- ======================
    -- TRANSFER
    -- ======================
    TAX = { impl = 0xAA },
    TAY = { impl = 0xA8 },
    TXA = { impl = 0x8A },
    TYA = { impl = 0x98 },

    -- ======================
    -- STACK / FLAGS (useful for tests)
    -- ======================
    PHA = { impl = 0x48 },
    PLA = { impl = 0x68 },
    PHP = { impl = 0x08 },
    PLP = { impl = 0x28 },

    -- ======================
    -- INCREMENT / DECREMENT
    -- ======================
    INX = { impl = 0xE8 },
    INY = { impl = 0xC8 },
    DEX = { impl = 0xCA },
    DEY = { impl = 0x88 },

    -- ======================
    -- BRANCHES (VERY IMPORTANT)
    -- ======================
    BEQ = { rel = 0xF0 },
    BNE = { rel = 0xD0 },
    BCS = { rel = 0xB0 },
    BCC = { rel = 0x90 },

    -- ======================
    -- JUMPS / SUBROUTINES
    -- ======================
    JMP = { abs = 0x4C },
    JSR = { abs = 0x20 },
    RTS = { impl = 0x60 },

    -- ======================
    -- LOGIC
    -- ======================
    AND = { imm = 0x29, zp = 0x25, abs = 0x2D },
    ORA = { imm = 0x09, zp = 0x05, abs = 0x0D },
    EOR = { imm = 0x49, zp = 0x45, abs = 0x4D },

    -- ======================
    -- COMPARE
    -- ======================
    CMP = { imm = 0xC9, zp = 0xC5, abs = 0xCD },

    -- ======================
    -- MISC
    -- ======================
    NOP = { impl = 0xEA },
    BRK = { impl = 0x00 },
}


function assembler.parseLine(line)
    --remove comments, replace all the special symbols with blank spaces
    line = line:gsub(";.*", "")

    --trim whitespace
    --[[ ^ is t ostart matching at the beginning of the line
    %s is a whitespace
    * is to repeat, so %s* means skip all leading places
    (.-) ==> () captures whatever matches inside this, . represents any character, so letters, numbers, symbols, spaces
    * inside the parenthesis would mean a greedy capture, where it grabs anything it can while the - means to take as little as possible, or the smallest chunk of text
    then we eat all the trailing whitespace after with another %s* and then we use a $ to go to the end of the line]]
    line = line:match("^%s*(.-)%s*$")

    --check if the line is empty

    if line =="" then
        return nil
    end

    --split into instruction and operand
    local instr, operand = line:match("^(%S+)%s*(.*)$")
    instr = instr:upper()
    print(instr .. operand)
    --extract the intention

    if #operand == 0 then
        return instr, "impl", nil
    --immediate addressing follows a #$45 format
    elseif operand:match("^#%$") then
        local val = tonumber(operand:sub(3), 16)
        return instr, "imm", val
    --memory mode either zero page $10 or absolute %0200
    elseif operand:match("^%$") then
        local val = tonumber(operand:sub(2),16)

        --check for zero page (0x00-0xFF)
        if val <= 0xFF then
            return instr, "zp", val
        else
            return instr, "abs", val

        end

    --immediate mode
    end

    --fallback, work in progress
    return instr, nil, nil

end



function assembler.assemble(lines)
    local bytes = {}

    for l, line in ipairs(lines) do
        local instr, mode, val = assembler.parseLine(line)

        if instr and asmMap[instr] then
            local opcode = asmMap[instr][mode]
            table.insert(bytes, opcode)

            if mode == "imm" or mode == "zp" then
                table.insert(bytes, val)
            elseif mode == "abs" then
                --insert a low byte
                table.insert(bytes, val % 256)
                --insert a high byte
                table.insert(bytes, math.floor(val / 256))
            end
        end
    end
    return bytes
end

function loadASM(filename)
    local lines = {}
    for line in io.lines(filename) do
        table.insert(lines,line)
        print(line)
    end

    return lines
end

code = {"LDA #$01",
    "STA $0200",
    "LDA #$05",
    "STA $0201",
    "LDA #$08",
    "STA $0202",
    "INX", "INY", "TAX"
}

ass_code = assembler.assemble(code)

for i, line in ipairs(ass_code) do
    print(string.format("%02x", line))
end








