"""Rebuild independent state and edge fixtures (optional Python 3.12).
No game or engine code is imported. Coordinates use flat cell indices.
The Godot checks only need the generated fixture, not Python.
"""
from collections import deque
from pathlib import Path
import json
import re
ROOT = Path(__file__).resolve().parent.parent
SOURCE = ROOT / "prompt" / "starter" / "routes.gd"
TARGET = ROOT / "reference" / "checks" / "expected.json"
DIRS = "LRUD"
DELTA = [-1,1,-7,7]
DEFLECT = dict(zip("<>^v",DELTA))

def simulate(board, state, command, required):
    pos, picked = state
    speed = DELTA[DIRS.index(command)]
    visited = set()
    while (pos,speed) not in visited:
        visited.add((pos,speed))
        nxt = pos + speed
        wrap = abs(speed)==1 and pos//7!=nxt//7
        if nxt not in range(42) or wrap or board[nxt]=="#":
            break
        pos = nxt
        piece = board[nxt]
        if piece == str(picked+1):
            picked += 1
            break
        if piece == "H" and picked == required:
            break
        if piece=="O":
            gates=[i for i,c in enumerate(board) if c=="O"]
            pos=gates[1] if pos==gates[0] else gates[0]
        elif piece in "abcd":
            speed=(-7,1,7,-1)[("abcd".index(piece)+picked)%4]
        else:
            speed = DEFLECT.get(piece,speed)
    else:
        return None
    return None if state==(pos,picked) else (pos,picked)

def states(board,budget):
    initial=(board.index("B"),0)
    size=max(int(c) for c in board if c.isnumeric())
    goal=(board.index("H"),size)
    # Unweighted graph through every state, even outside the stamp budget.
    todo = deque([initial])
    path = {initial:""}
    count = {initial:1}
    inverse = {}
    edges = {}
    while todo:
        current=todo.popleft()
        nxts=[]
        for d in DIRS:
            child = None if current == goal else simulate(board,current,d,size)
            nxts.append(child)
            if child is None:
                continue
            inverse.setdefault(child,[]).append(current)
            if child not in path:
                path[child]=path[current]+d
                count[child]=count[current]
                todo.append(child)
            elif len(path[child]) == len(path[current])+1:
                count[child]+=count[current]
        edges[current]=nxts
    # Reverse BFS computes exact remaining distance to delivery, without
    # consulting the hint implementation and without imposing a tie-break.
    dist={goal:0}
    todo.append(goal)
    while todo:
        child=todo.popleft()
        for parent in inverse.get(child,[]):
            if parent not in dist:
                dist[parent]=1+dist[child]
                todo.append(parent)
    assert len(path[goal])<=budget
    def paths_from(v):
        if v==goal:
            yield ()
            return
        for w in set(edges[v]):
            if dist.get(w,999)==dist[v]-1:
                for rest in paths_from(w):
                    yield (w[0],)+rest
    signatures=set(paths_from(initial))
    if "O" in board:
        assert len(signatures)>=2 and len(path[goal])==budget
    else:
        assert count[goal]==len(signatures)==1
    cases=[]
    for state,via in path.items():
        if len(via)>=budget or state==goal: continue
        cost = dist.get(state,999)
        choices = []
        for dest in edges[state]:
            if dest is None:
                choices.append(None)
            else:
                end = "sent" if dest==goal else ("empty" if len(via)+1==budget else "flying")
                choices.append([*dest,end])
        cases.append([via,*state,cost if cost<=budget-len(via) else 0,choices])
    print(f"{path[goal]:15s} shortest={dist[initial]:2d} paths={len(signatures):2d}   positions={len(cases):3d}   edges={4*len(cases):3d}")
    return cases

def generate():
    source=SOURCE.read_text(encoding="utf-8")
    # Extract only stamp budgets and fixed-width layout literals.
    rows=re.findall(r'"([.BOHabcd#1234<>^v]{7})"',source)
    budgets=[int(i) for i in re.findall(r'",\s*(\d+),\s*\[',source)]
    assert len(budgets)==16 and len(rows)==96
    data=[states("".join(rows[n*6:n*6+6]),cap) for n,cap in enumerate(budgets)]
    total=sum(map(len,data))
    print("TOTAL",total,"decision states /",4*total,"directed input checks")
    return json.dumps(data,separators=(",",":"))+"\n"

if __name__=="__main__":
    import sys
    text=generate()
    if "--write" in sys.argv[1:]:
        TARGET.write_text(text,encoding="utf-8",newline="\n")
        print("Saved expected.json")
    elif TARGET.read_text(encoding="utf-8")==text:
        print("MATCH expected.json")
    else:
        raise SystemExit("Mismatch in expected.json")
