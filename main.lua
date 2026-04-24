local mem = {}
local cpu = {A = 0, X = 0, Y = 0, SP = 0, PC = 0 }
local font
local running, stepMode = false, false
local monitorStart = 0x0200
local screenX, screenY = 10,10
local scale = 10

--minimal 6502 opcodes, format hexcode = opcode, bytes to skip, mode
local opcodes = {
    --load A registers
    [0xA9] = {'LDA', 2, 'imm'},
    [0xA5] = {'LDA', 2, 'zp'},
    [0xAD] = {'LDA', 3, 'abs'},
    --load Y registers
    [0xA0] = {'LDY', 2, 'imm'},
    [0xA4] = {'LDY', 2, 'zp'},
    [0xAC] = {'LDY', 3, 'abs'},
    --load X registers--
    [0xA2] = {'LDX', 2, 'imm'},
    [0xA6] = {'LDX', 2, 'zp'},
    [0xAE] = {'LDX', 3, 'abs'},
    --store A registers
    [0x8D] = {'STA', 3, 'abs'},
    [0x85] = {'STA', 2, 'zp'},
    --store Y registers
    [0x8C] = {'STY', 3, 'abs'},
    [0x84] = {'STY', 2, 'zp'},

    --store X registers
    [0x8E] = {'STX', 3, 'abs'},
    [0x86] = {'STX', 2, 'zp'},
    --subroutines
    [0x20] = {'JSR', 3, 'abs'},
    [0x60] = {'RTS', 1, 'impl'},
    [0x00] = {'BRK', 1, 'impl'},
    [0xEA] = {'NOP', 1, 'impl'},
    --increases
    [0xE8] = {'INX', 1, 'impl'},
    [0xC8] = {'INY', 1, 'impl'},
    --transfers
    [0xAA] = {'TAX', 1, 'impl'},
    [0xA8] = {'TAY', 1, 'impl'},
    [0x8A] = {'TXA', 1, 'impl'},
    [0x98] = {'TYA', 1, 'impl'},
    --branches
    [0xD0] = {'BNE', 2, 'rel'},
    [0xF0] = {'BEQ', 2, 'rel'}
}

function love.load()

code = {0xA2}
--loading in the 32kB memory and setting it all to zero
for i = 1, 0x8000 do mem[i] = 0 end
--This fills up the memory form zero to 32768

    --setting default values for the processor as determined before
    cpu.A = 0xFF --256
    cpu.X =0xFF  --256
    cpu.Y = 0xFF --256
    cpu.PC = 0x0600 --1536
    cpu.flags = 0x24 --%00100100 or #36
    cpu.cycles = 0
end
    --checks individual flag out of the 7 possible flags NV-BDIZC
function cpu.getFlag(self, flag)
    return bit.band(self.flags, flag) ~=0
end

--[[Bit:        7  6  5  4  3  2  1  0
                │  │  │  │  │  │  │  │
    Flag:       N  V  -  B  D  I  Z  C
                │  │  │  │  │  │  │  └── Carry
                │  │  │  │  │  │  └───── Zero
                │  │  │  │  │  └─────── Interrupt Disable
                │  │  │  │  └────────── Decimal Mode
                │  │  │  └───────────── Break
                │  │  └─────────────── Unused  i
                │  └────────────────── Overflow
                └───────────────────── Negative ]]--

--setting individual flags
function cpu.setFlag(self, flag, val)
--if there are no flags then set flags to zero
    if not self.flags then self.flags = 0 end
    --if there is a value then do bitwise OR between self.flags and flag
    if val then
        self.flags = bit.bor(self.flags,flag)
    else
        --else do bitwise AND between self.flags and not flag, this clears out the bad value and leaves the untouched flags
        self.flags = bit.band(self.flags, bit.bnot(flag))
    end
end


--loading from memory operations
function cpu.LDA(self, mode)
        local val

        if mode =='imm' then --immediate mode
            self.A= mem[self.PC + 1]
            self:updateZN(self.A)
            self.PC = self.PC + 2 --skip two bytes
        elseif mode == "zp" then --zero page mode
            local addr = mem[self.PC + 1]
            self.A = mem[addr + 1]
            self:updateZN(self.A)
            self.PC = self.PC + 2
        elseif mode == 'abs' then --absolute address mode is stored as opcode low byte high byte
            --6502 CPU reads the absolute address as high low so for example AD 01 02 should be read as AD 0x0201 or LDA 0x0201
            local lo = mem[self.PC + 1] --low byte
            local hi = mem[self.PC + 2] --high byte
            --this means that the high byte must be left shifted 8 bits and then added to the low byte
            local addr = lo + bit.lshift(hi,8)
            self.A = mem[addr + 1]
            self:updateZN(self.A)
            self.PC = self.PC + 3 --skip three bytes
        end
end

function cpu.LDX(self, mode)
    local val

    if mode =='imm' then
        self.X = mem[self.PC + 1]
        self:updateZN(self.X)
        self.PC = self.PC + 2
    elseif mode == "zp" then
        local addr = mem[self.PC + 1]
        self.X = mem[addr + 1]
        self:updateZN(self.X)
        self.PC = self.PC + 2
    elseif mode == 'abs' then
        local lo = mem[self.PC + 1]
        local hi = mem[self.PC + 2]
        local addr = lo + bit.lshift(hi,8)
        self.X = mem[addr + 1]
        self:updateZN(self.X)
        self.PC = self.PC + 3
    end
end

function cpu.LDY(self, mode)
    local val

    if mode =='imm' then
        self.Y = mem[self.PC + 1]
        self:updateZN(self.Y)
        self.PC = self.PC + 2
    elseif mode == "zp" then
        local addr = mem[self.PC + 1]
        self.Y = mem[addr + 1]
        self:updateZN(self.Y)
        self.PC = self.PC + 2
    elseif mode == 'abs' then
        local lo = mem[self.PC + 1]
        local hi = mem[self.PC + 2]
        local addr = lo + bit.lshift(hi,8)
        self.Y = mem[addr + 1]
        self:updateZN(self.Y)
        self.PC = self.PC + 3
    end
end

--storage operations
function cpu.STA(self,mode)
    local addr

    if mode == 'zp' then
        addr = mem[self.PC + 1]
        mem[addr + 1] = self.A
        self.PC = self.PC + 2
    elseif mode == 'abs' then
        local lo = mem[self.PC + 1]
        local hi = mem[self.PC + 2]
        addr = lo + bit.lshift(hi,8)
        mem[addr + 1] = self.A
        self.PC = self.PC + 3
    end
end

function cpu.STX(self,mode)

    local addr

    if mode == 'zp' then
        addr = mem[self.PC + 1]
        mem[addr + 1] = self.X
        self.PC = self.PC + 2
    elseif mode == 'abs' then
        local lo = mem[self.PC + 1]
        local hi = mem[self.PC + 2]
        addr = lo + bit.lshift(hi,8)
        mem[addr + 1] = self.X
        self.PC = self.PC + 3
    end
end

function cpu.STY(self,mode)
    local addr

    if mode == 'zp' then
        addr = mem[self.PC + 1]
        mem[addr + 1] = self.Y
        self.PC = self.PC + 2
    elseif mode == 'abs' then
        local lo = mem[self.PC + 1]
        local hi = mem[self.PC + 2]
        addr = lo + bit.lshift(hi,8)
        mem[addr + 1] = self.Y
        self.PC = self.PC + 3
    end
end

--step function
function cpu.step(self)

    local opcode = mem[self.PC + 1]
    local info = opcodes[opcode]
    if not info then
        self.PC = self.PC + 1
        return true
    end

    local instruction, size, mode = unpack(info)

    if instruction == 'LDA' then self:LDA(mode)
    elseif instruction == 'LDX' then self:LDX(mode)
    elseif instruction == 'LDY' then self:LDY(mode)
    elseif instruction == 'STA' then self:STA(mode)
    elseif instruction == 'STX' then self:STX(mode)
    elseif instruction == 'STY' then self:STY(mode)
    end

    return true

end

function cpu.updateZN(self,value)
    self:setFlag(0x02, value ==0)
    self:setFlag(0x80, value >=0x80)
end





function love.update(dt)

end

function love.draw()
love.graphics.rectangle("line",100,100,100,100)
love.graphics.print("A = "..cpu.A, 0, 0)
love.graphics.print("X = "..cpu.X, 200, 0)
love.graphics.print("Y = "..cpu.Y, 400, 0)
end

