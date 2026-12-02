import sys,glob;import os;sys.path.insert(0,os.path.dirname(os.path.abspath(__file__)));import bvh2json as b
L=[("104_13","Stumble",0,4.6),("111_21","RollOver",12.5,18),("13_17","Boxing1",6.8,11.3),("13_18","Boxing2",10.1,14.6),
("135_04","FrontKick",2.7,7.2),("135_07","RoundKick",3.2,7.7),("135_09","StepPunch",10.1,14.6),("135_11","SideKick",4.4,8.9),
("14_01","Boxing3",21.3,25.8),("141_14","PunchKick",0,4.8),("143_23","Punching",1.6,6.1),("143_24","Kicking",1.5,6.0),
("144_01","Cartwheel2",11.9,16.4),("144_05","FrontKick2",4.4,8.9),("144_07","BlockL",12.4,16.9),("144_09","FrontKickL",3.4,7.9),
("144_13","PunchComboL",7.0,11.5),("144_20","PunchCombo",7.4,11.9),("144_26","BlockR",3.1,7.6),("02_05","PunchStrike",9.4,13.9),
("02_07","Swordplay",13.0,17.5),("49_06","Cartwheel",0,4.0)]
os.makedirs('json',exist_ok=True)
for code,nm,t0,t1 in L:
    fn=glob.glob(f'CMU/*/{code}.*.bvh')[0]
    n=b.convert(fn,max(t0,0.1),t1,30,f'json/CMU_{nm}.json');print(nm,n)
