# Closed curved eye shell with integrated pupil, sclera and eyelid strips
for s in (-1,1):
    contour=[(21,382,383),(24,363,384),(29,344,385),(36,327,386),(43,316,386),(51,308,386),(60,304,385),(70,303,383),(81,306,381),(91,312,378),(100,321,375),(108,332,371),(115,343,365),(122,351,358),(126,353,354)]
    vs=[];fs=[];cs=[]
    for k,(x,top,bot) in enumerate(contour):
        band=min(9,(bot-top)*.24)
        for z in [top,top+band,(top+bot)/2,bot-2 if bot-top>6 else bot-.25,bot]:
            dx=x+(3*sin((z-315)/70*pi) if k==6 else 0)
            vs.append((s*dx,face(dx,z)+3.4+3*sin(k*pi/14)*sin((z-top)/(bot-top)*pi),z))
    n=len(vs)
    vs.extend([(x,y-10,z) for x,y,z in vs[:]])
    for i in range(14):
        for j in range(4):
            a=i*5+j
            quad=[a,a+1,a+6,a+5]
            fs.extend([quad,[n+q for q in reversed(quad)]])
            cs.extend([coal if i<6 or i>=12 or j==0 else ivory,coal])
    perimeter=list(range(0,75,5))+[71,72,73]+list(range(74,0,-5))+[3,2,1]
    for i,a in enumerate(perimeter):
        d=perimeter[(i+1)%len(perimeter)]
        fs.append([d,a,a+n,d+n]);cs.append(coal)
    patch(vs,fs,cs)
    # rising line along curved jaw
    tube([(s*x,y,z) for x,y,z in [(0,924,416),(6,923,419),(12,919.8,421),(18,918.7,420),(24,918,417),(30,918,412)]],[1.45,1.55,1.6,1.55,1.4,1],coal,6)
tube([(0,933,403),(0,925,417)],[1.45,1.45],coal,6)
oval([(0,922,385,9,11),(0,927,388,17,16),(0,933,392,16,12),(0,932,405,3,4),(0,931,406,1,2)],coal,12)