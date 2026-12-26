for s in [-1,1]:
    rim=[(48,816,247),(69,786,207),(154,711,131),(162,704,128),(165,704,135),(179,712,261),(180,723,290),(141,749,357),(93,802,322)]
    inside=[(70,811,266),(97,789,214),(153,717,157),(155,715,157),(155,716,161),(150,724,253),(147,732,285),(119,756,331),(91,795,304)]
    inner=[(x*.88+14,y-19,.89*z+26) for x,y,z in inside]
    rear=[(61,706,248),(75,695,211),(154,700,135),(161,699,130),(164,698,136),(179,651,260),(178,657,289),(141,665,353),(94,679,323)]
    rows=[[(s*x,y,z) for x,y,z in row] for row in [rear,rim,inside,inner]]
    n=len(rim);fs=[];cs=[]
    for j,c in enumerate([rust,rust,ivory]):
        for i in range(n):
            a=j*n+i;d=j*n+(i+1)%n
            fs.append([a,d,d+n,a+n]);cs.append(fur if j==1 and i<=1 else c)
    for i in range(n):
        d=(i+1)%n
        fs.extend([[d,i,4*n],[3*n+i,3*n+d,4*n+1]])
        cs.extend([fur if i<3 or i==8 else rust,peach if i in [6,7] else ivory])
    patch(sum(rows,[])+[(s*112,648,274),(s*125,719,247)],fs,cs)