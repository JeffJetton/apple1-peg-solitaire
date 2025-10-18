# Apple 1 Peg Solitaire
    
<img src="https://github.com/JeffJetton/apple1-peg-solitaire/blob/main/img/screenshot.png" width="400">

Also known as "Peg Game" or "Hi-Q".

Start by removing one "peg" (pegs are represented by letters) to leave an empty spot. Hop a peg over an adjacent peg and onto the empty spot beyond it to remove the hopped-over peg. Repeat until no more moves can be made.

The fewer pegs left, the better! Can you leave only one?

768 bytes (3/4 of a K). Loads into address $0300.

## Files in the Repo:

* **pegsoli.asm**
    * The 6502 assembly language source code
    * I used [dasm](https://dasm-assembler.github.io/) to assemble this, but other 6502 assemblers should work without too much tweaking
    
* **pegsoli.bin**
    * Assembled binary file
    * The first two bytes in the file are the (little-endian) origin address of the code: $0300

* **pegsoli.js**
    * Javascript "tape file" format, compatible with Will Scullin's [Apple 1js emulator](https://www.scullinsteel.com/apple1/)
    * You can use this with a local copy of the emulator by putting the file in the `/tapes` directory and adding a reference to it in `apple1.htm`
    
* **pegsoli.txt**
    * Typed version of program in "Woz Monitor" hex format
    * Many emulators will let you copy/paste or otherwise load this in
    * You can also send this over to a real Apple 1 (or replica/clone) via serial connection

