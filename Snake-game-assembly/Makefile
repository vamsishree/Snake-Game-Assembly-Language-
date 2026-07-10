all: snake snake_start

# C files
.c.o:
	gcc -Os -Wall -g -c $<

# Assembly files
snake.o: snake.asm
	as -gstabs $^ -o $@
start.o: start.asm
	as -gstabs $^ -o $@
workaround.o: workaround.asm
	as -gstabs $^ -o $@

# snake
snake: main.o snake.o helpers.o workaround.o
	gcc -no-pie -lncurses $^ -o $@

# snake_start
snake_start: start.o snake.o helpers.o workaround.o
	gcc -lncurses -lc -nostdlib $^ -o $@

clean:
	rm -f *~
	rm -f *.o
	rm -f snake snake_start
