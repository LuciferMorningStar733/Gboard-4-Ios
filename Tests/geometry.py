"""Rectify measured photo landmarks to a unit keyboard plane. Needs numpy."""
from pathlib import Path
import sys,json,numpy as np,csv
data=json.load(open('Shared/layout_spec.json'))
def row(xs,y,dy,w):
 return [(x,y+(x-xs[0])*dy,w if type(w)==int else w[i]) for i,x in enumerate(xs)]
letters=row([182,247,312,377,441,506,570,635,700,766],670,-.031,58)+row([187,251,315,379,443,507,571,635,700,766],742,-.031,57)+row([223,287,351,414,478,541,605,669,734],814,-.031,57)+row([212,291,354,417,480,543,606,671,751],888,-.031,[88]+[57]*7+[89])+row([217,294,357,514,672,751],961,-.031,[86,56,56,246,56,87])
symbols=row([197,257,317,377,437,497,557,617,678,739],749,-.026,53)+row([203,262,321,382,441,500,559,619,678,739],838,-.026,53)+row([223,296,355,414,473,532,591,650,724],925,-.026,[81]+[52]*7+[82])+row([230,301,359,505,650,723],1009,-.026,[79,50,51,227,52,80])
pad=[(164,709,90),(167,773,89),(170,831,88),(174,900,87)]+row([288,437,584,703],700,-.044,[145,140,140,87])+row([292,441,588,706],799,-.044,[144,140,140,87])+row([297,444,591,709],896,-.044,[143,140,139,87])+row([180,258,332,447,562,634,711],987,-.044,[89,56,76,141,75,56,86])
pages=[('letters',332,[(139,552),(807,532),(804,987),(167,1004)],letters),('symbols',331,[(157,636),(777,619),(773,1035),(183,1051)],symbols),('numpad',330,[(102,575),(757,550),(763,1007),(126,1036)],pad)]
out={}
def transform(m,x,y):
 a=m@np.array([x,y,1]);return a[:2]/a[2]
with open('docs/key-measurements.csv','w') as f:
 writer=csv.writer(f,lineterminator='\n');writer.writerow('mode key measured_x measured_y measured_width layout_x layout_y layout_width center_error_pct_width width_error_pct_width'.split())
 for name,num,quad,land in pages:
  A=[];b=[]
  for (x,y),(u,v) in zip(quad,[(0,0),(1,0),(1,1),(0,1)]):
   A.extend([[x,y,1,0,0,0,-x*u,-y*u],[0,0,0,x,y,1,-x*v,-y*v]]);b.extend([u,v])
  m=np.append(np.linalg.solve(A,b),1).reshape(3,3)
  keys=data['pages'][name]['keys']
  assert len(land)==len(keys)
  marks=[];errors=[];widths=[]
  for k,(x,y,w) in zip(keys,land):
   u,v=transform(m,x,y)
   width=transform(m,x+w/2,y)[0]-transform(m,x-w/2,y)[0]
   marks.append([u,v,width])
   dx=k['x']+k['w']/2-u;dy=k['y']+k['h']/2-v
   err=np.hypot(dx,dy*280/428)*100;dw=(k['w']-width)*100
   errors.append(err);widths.append(abs(dw))
   writer.writerow([name,k['id']]+[round(t,5) for t in [u,v,width,k['cx'],k['cy'],k['w'],err,dw]])
  print(name,len(keys),'max center / width error %',round(max(errors),3),round(max(widths),3),'outside 2%',sum(e>2 for e in errors))
  out[name]=dict(num=num,matrix=np.linalg.inv(m).flatten().tolist(),keys=keys,marks=marks,errors=errors,widths=widths)
json.dump(out,open('docs/planes.json','w'))
