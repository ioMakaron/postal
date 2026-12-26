for s in (-1,1):
    part='Arm'+str(s)
    # separate working shoulder pivot, tapered cuff, glove and thumb
    tube([(s*x,787,z) for x,z in [(48,508),(64,515),(81,531),(106,555),(132,582),(142,592),(143,594)]],[17,26,25,24,26,26,23],lambda j,i:amber if j==2 else navy,14)
    tube([(s*127,787,580),(s*146,787,602),(s*157,786,610)],[17,18,18],sole,10)
    tube([(s*x,785,z) for x,z in [(143,598),(156,613),(166,625),(175,636)]],[15,19,23,18],leather,10)
    for start,mid,end in [((152,617),(142,631),(130,648)),((159,632),(169,652),(178,676)),((171,632),(188,654),(199,672)),((179,624),(195,637),(212,650))]:
        a=Vector(start);m=Vector(mid);f=Vector(end)
        path=[a,m,f.lerp(m,.21),f.lerp(m,.07),f]
        tube([(s*p.x,785+off,p.y) for p,off in zip(path,[0,0,2,4,6])],[10,8.7,7.5,5.8,3.4],leather,8)
    part='Leg'+str(s)
    oval([(s*x,y,z,w,d) for x,y,z,w,d in [(33,792,650,21,25),(36,800,676,20,23),(43,793,733,18,19),(49,785,789,16,18),(49,784,812,17,18)]],sole,12)
    # continuous ankle-to-toe boot upper
    oval([(s*x,y,z,w,d) for x,y,z,w,d in [(50,786,781,28,32),(50,786,785,30,34),(51,786,800,29,33),(53,789,820,28,35),(55,807,831,34,55),(60,814,841,42,65),(62,816,855,46,70),(63,816,873,46,71)]],leather,16,.77)
    oval([(s*63,818,z,w,d) for z,w,d in [(870,48,72),(873,50,75),(882,50,75),(884,48,73)]],sole,16,.53)
    for j in range(5):
        for k in [-1,1]:
            offset=18 if j==0 or j==4 else 23
            oval([(s*63+k*offset,758+30*j,z,w,11) for z,w in [(882,offset-2),(893,offset-3)]],sole,8,.47)
    for i in [-1,1]:
        tube([(s*(53+dx),y,815+i*dz) for dx,y,dz in [(-20,814,-12),(-10,820,-6),(0,825,0),(10,820,6),(20,814,12)]],[4.2]*5,amber,6)
    tube([(s*(55+dx),y,z) for dx,y,z in [(-19,854,831),(0,860,828),(19,854,831)]],[3.8]*3,amber,6)