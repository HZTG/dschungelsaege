#!/usr/bin/env python3
"""Prüf-Hilfe: startet Godot mit Fernprüfung. Schreibt das Spiel STILL Sekunden nichts mehr, wird es angehalten und der Script-Stapel gedruckt.
Aufruf: waechter.py STILL LOG PORT -- befehl..."""
import socket,struct,subprocess,sys,threading,time,os
still=int(sys.argv[1]);log=sys.argv[2];port=int(sys.argv[3]);cmd=sys.argv[5:]
def s(t):
    b=t.encode();return struct.pack('<II',4,len(b))+b+b'\0'*(-len(b)%4)
def msg(name):
    b=struct.pack('<II',28,3)+s(name)+struct.pack('<Ii',2,1)+struct.pack('<II',28,0)
    return struct.pack('<I',len(b))+b
srv=socket.socket();srv.setsockopt(socket.SOL_SOCKET,socket.SO_REUSEADDR,1);srv.bind(('127.0.0.1',port));srv.listen(1)
out=open(log,'wb');i=cmd.index('--') if '--' in cmd else len(cmd)
p=subprocess.Popen(cmd[:i]+['--remote-debug','tcp://127.0.0.1:%d'%port]+cmd[i:],stdout=out,stderr=subprocess.STDOUT)
srv.settimeout(60);c,_=srv.accept();c.settimeout(None);halt=[False];frei=[]
def lesen():
    buf=b''
    while True:
        try:d=c.recv(1<<20)
        except OSError:return
        if not d:return
        buf+=d
        while len(buf)>=4:
            n=struct.unpack('<I',buf[:4])[0]
            if len(buf)<4+n:break
            m=buf[4:4+n];buf=buf[4+n:]
            if b'debug_enter' in m[:80] and not halt[0]:c.sendall(msg('continue'))  # Skriptfehler halten sonst an
            if b'stack_dump' in m[:80]:frei.append(m)
threading.Thread(target=lesen,daemon=True).start()
while p.poll() is None:
    time.sleep(2)
    if time.time()-os.path.getmtime(log)>still:
        halt[0]=True
        for r in range(3):
            frei.clear();c.sendall(msg('break'));time.sleep(4);c.sendall(msg('get_stack_dump'));time.sleep(4)
            print('HAENGT, Stapel %d:'%r,[bytes(x for x in m if 31<x<127 or x==0).replace(b'\0',b' ').decode() for m in frei] or 'keine Antwort',flush=True)
            for m in frei:
                import re
                for q in re.finditer(rb'(res://[\w./]+\.gd)\0*\x02\0\0\0(....)',m,re.S):print('  ',q[1].decode(),struct.unpack('<I',q[2])[0],flush=True)
            c.sendall(msg('continue'));time.sleep(3)
        os.system('top -H -b -n1 -p %d | head -20; which gdb && gdb -p %d -batch -ex "thread apply all bt 12" 2>/dev/null | tail -150'%(p.pid,p.pid))
        p.kill();sys.exit(125)
sys.exit(p.returncode)
