import socket,time,os,struct
def tcp(h,p):
    t=time.time()
    try: s=socket.create_connection((h,p),5); s.close(); return 'ok %.2f'%(time.time()-t)
    except Exception as e: return repr(e)
for h,p in [('tomfol.io',8890),('broker.hivemq.com',1883),('broker.hivemq.com',8883),('broker.emqx.io',1883),('broker.emqx.io',8883),('test.mosquitto.org',1883),('test.mosquitto.org',8886),('ntfy.sh',443),('us-east.nodetunnel.io',8080),('relay.nodetunnel.io',9998)]: print(h,p,tcp(h,p),flush=True)
def stun(h,p,s):
    s.sendto(struct.pack('>HHI',1,0,0x2112A442)+os.urandom(12),(socket.gethostbyname(h),p)); s.settimeout(3)
    try:
        d,_=s.recvfrom(999); i=20
        while i<len(d):
            t,l=struct.unpack('>HH',d[i:i+4])
            if t==0x20: return struct.unpack('>H',d[i+6:i+8])[0]^0x2112
            i+=4+l+(-l%4)
        return d
    except Exception as e: return repr(e)
s=socket.socket(socket.AF_INET,socket.SOCK_DGRAM);s.bind(('0.0.0.0',7777))
for h,p in [('stun.l.google.com',19302),('stun1.l.google.com',19302),('stun.cloudflare.com',3478),('stun.nextcloud.com',443)]: print('stun ext port',h,stun(h,p,s),flush=True)
try:
    c=socket.create_connection(('tomfol.io',8890),5); c.settimeout(5); c.sendall(b'register-host\n'); time.sleep(1); r=c.recv(999).decode(); print(r.replace(r.split('set-pid ')[-1].strip(),'PID') if 'set-pid' in r else r, [len(x) for x in r.split()])
    pid=r.split('set-pid ')[1].strip(); s.sendto(pid.encode(),(socket.gethostbyname('tomfol.io'),8809)); print('remote reg',s.recvfrom(99)[0])
except Exception as e: print('noray',repr(e))
