WINDOW_WIDTH = 800
WINDOW_HEIGHT = 600
WINDOW_TITLE = "emulator"

local mem = {}
local cpu = {A = 0, X = 0, Y = 0, SP = 0, PC = 0 }
local font
local running, stepMode = false, false
local monitorStart = 0x0200
local screenX, screenY = 10,10
local scale = 10

--minimal 6502 opcodes
local opcodes = {
    [0xA9] = {'LDA', 2, 'imm'},
    [0xA5] = {'LDA', 2, 'zp'},
    [0xAD] = {'LDA', 3, 'abs'},
    [0x8D] = {'STA', 3, 'abs'},
    [0x85] = {'STA', 2, 'zp'},
    [0x20] = {'JSR', 3, 'abs'},
    [0x60] = {'RTS', 1, 'impl'},
    [0x00] = {'BRK', 1, 'impl'},
    [0xEA] = {'NOP', 1, 'impl'},
    [0xE8] = {'INX', 1, 'impl'},
    [0xC8] = {'INY', 1, 'impl'},
    [0xAA] = {'TAX', 1, 'impl'},
    [0xA8] = {'TAY', 1, 'impl'},
    [0x8A] = {'TXA', 1, 'impl'},
    [0x98] = {'TYA', 1, 'impl'},
    [0xD0] = {'BNE', 2, 'rel'},
}

function love.load()


love.window.setTitle = ("NES Emulator")
love.window.setMode(WINDOW_WIDTH, WINDOW_HEIGHT)

--loading in the 32kB memory and setting it all to zero
for i = 0, 0x8000 do mem[i] = 0 end

    cpu.A = 0xFF --default values
    cpu.X =0xFF --default values
    cpu.Y = 0xFF --default values
    cpu.PC = 0x0600
    cpu.cycles = 0

    --checks individual flag out of the 7 possible flags NV-BDIZC
    function cpu.getFlag(self, flag)
    return bit.band(self.flags, flag) ~=0
    end

    end

    function love.update(dt)

    end

    function love.draw()
    love.graphics.rectangle("line",100,100,100,100)
    love.graphics.print("A = "..cpu.A, 0, 0)
    love.graphics.print("X = "..cpu.X, 200, 0)
    love.graphics.print("Y = "..cpu.Y, 400, 0)
    end

