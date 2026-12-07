#!/usr/bin/env python3
"""South-Indian-targeted WPA2 wordlist (name+number style). 8..63 chars. Deterministic."""
import itertools, random
first="""arjun vishnu krishna ram ravi kumar suresh ramesh rajesh mahesh ganesh anand arun kiran manoj vijay ajith surya dhanush prabhas mohan hari gopi bala karthik sathish prakash deepak rahul akhil akash nikhil aswin ashwin aravind gokul athul amal abhijith sachin sanjay naveen praveen dinesh lokesh harish girish jayan shaji biju sibi jithin jibin jerin anoop ajay vivek vinod sunil rohith rohit aditya adithya sreehari sreeram vishal goutham gautham yash sooraj vishak vishnuraj midhun midhal nithin nithish sharath bharath bharat sidharth siddharth jeeva jeevan kishore kishor manu manav tijo tiju jofin jofy alex albin aby aju ajo bibin binu bini roshan roshni sojan sojin""".split()
fem="""priya divya deepa lakshmi lakshmy meera anjali kavya keerthi swathi sruthi aparna archana gayathri sandhya shruti pooja neha sneha remya reshma athira aswathy parvathy revathi nithya anusree amrutha haritha krishnapriya devika malavika nazriya keerthana ananya saranya aishwarya anju manju maya maria mary merin milka nimmy ancy jiya jisha jincy jaya jeeja soumya sowmya sumi simi smitha swetha shwetha vidya vineetha reshmi""".split()
sur="nair menon pillai warrier kurup iyer iyengar reddy naidu rao sharma varma raja chettiar gowda shetty hegde bhat achari namboothiri thampi panicker kartha menon".split()
place="kerala kochi cochin calicut kozhikode trivandrum thiruvananthapuram ernakulam thrissur kottayam kannur kollam palakkad malappuram wayanad idukki alappuzha chennai madras coimbatore madurai trichy salem bangalore bengaluru mysore mangalore hyderabad vijayawada vizag guntur warangal tirupati munnar alleppey kumarakom kovalam vellore erode tirupur nellore".split()
culture="onam vishu pongal deepavali diwali sabarimala ayyappa guruvayur mallu malayali tamizh tamil telugu kannada dravida mohanlal mammootty lalettan dulquer nivin tovino prithviraj fahadh suriya rajinikanth thalaivar dhoni kohli sachin rcb csk shiva murugan ganesha padmanabha saraswati guruvayurappan".split()
common="password admin welcome qwerty love god family home internet wifinet wireless broadband asianet keralavision".split()
bases=sorted(set(w.lower() for g in (first,fem,sur,place,culture,common) for w in g))
years=[str(y) for y in range(1970,2026)]
nums=["123","1234","12345","123456","1122","007","786","143","111","000","999","321","456","789","2020","2024","2025","@123","@1234","#123","101","12345678","@12345"]
cap=lambda w:w.capitalize()
out=set()
def add(s):
    if 8<=len(s)<=63: out.add(s)
for b in bases:
    for n in nums+years: add(b+n); add(cap(b)+n)
    for s in ("@123","india","kerala","123","@1234","143","786"): add(b+s); add(cap(b)+s)
    add("i"+b+"123"); add(b+"@gmail")
for a,c in itertools.product(first, sur+["kumar","raj","krishna","dev","mon","kutty"]):
    add((a+c).lower()); add(cap(a)+cap(c)); add((a+c).lower()+"123"); add((a+c).lower()+"@123")
for a,c in itertools.product(first[:50], fem[:40]):
    add((a+c).lower())
for p in place:
    for n in nums+years: add(p+n); add(cap(p)+n)
c=sorted(out); random.seed(1947); random.shuffle(c); c=c[:50000]
open("south-indian-50k.txt","w").write("\n".join(c)+"\n"); print("south-indian:",len(c))
