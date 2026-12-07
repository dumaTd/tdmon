#!/usr/bin/env python3
"""Pan-India targeted WPA2 wordlist (name+number style). 8..63 chars. Deterministic."""
import itertools, random
first="""amit rahul rohit rohan raj raju ravi vikram vikas vishal deepak anil sunil ajay vijay manish manoj sachin sourav virat dhoni yuvraj akash arjun aditya aryan abhishek akshay siddharth kunal karan varun sameer nikhil pankaj prashant gaurav saurabh harsh yash dev kabir aarav ishaan reyansh krish shivam shubham ankit ankur ashish atul bhavesh chirag dhruv gagan jatin mohit naveen nitin pawan rakesh ramesh sandeep sanjay santosh shankar suresh tarun uday umesh vinay vivek yogesh imran kabir faisal""".split()
fem="""priya pooja neha sneha anjali kavya isha riya sakshi shreya ananya aditi divya swati nidhi deepika aishwarya kareena katrina alia sonam radha sita gita meena rani simran komal payal anita sunita sarita kavita geeta seema reena meera nisha ritu rekha asha usha mamta kiran jyoti preeti pinky guddi bhavna shruti tanvi ishita""".split()
sur="sharma verma gupta singh kumar yadav patel shah mehta jain agarwal bansal chauhan rathore reddy nair iyer das roy bose mukherjee chatterjee kapoor khanna malhotra sinha mishra tiwari dubey pandey thakur rawat negi bisht joshi bhatt desai shetty".split()
city="delhi mumbai bombay kolkata calcutta chennai bangalore hyderabad pune ahmedabad jaipur lucknow kanpur nagpur indore bhopal patna surat vadodara ludhiana agra nashik ranchi guwahati chandigarh amritsar varanasi meerut rajkot".split()
word="india bharat hindustan namaste cricket bollywood shahrukh salman aamir amitabh rajni jaihind vandematram incredibleindia".split()
god="krishna shiva ganesh hanuman ram laxmi durga kali sai saibaba radhe hare omnamah mahadev jaimatadi bajrangbali".split()
common="password india123 admin welcome qwerty bharat123 letmein".split()
bases=sorted(set(w.lower() for g in (first,fem,sur,city,word,god,common) for w in g))
years=[str(y) for y in range(1970,2026)]
nums=["123","1234","12345","123456","1122","007","786","143","111","000","999","321","456","789","2020","2024","2025","@123","@1234","#123","101","12345678","@12345"]
cap=lambda w:w.capitalize()
out=set()
def add(s):
    if 8<=len(s)<=63: out.add(s)
for b in bases:
    for n in nums+years: add(b+n); add(cap(b)+n)
    for s in ("@123","india","123","@1234","143","786","@gmail"): add(b+s); add(cap(b)+s)
    add("i"+b+"123")
for a,c in itertools.product(first, sur+["kumar","raj","singh","dev"]):
    add((a+c).lower()); add(cap(a)+cap(c)); add((a+c).lower()+"123"); add((a+c).lower()+"@123")
for a,c in itertools.product(first[:50], fem[:40]):
    add((a+c).lower())
for a,c in itertools.product(first[:72], first[:72]):
    if a!=c: add((a+c).lower())
for p in city:
    for n in nums+years: add(p+n); add(cap(p)+n)
c=sorted(out); random.seed(1947); random.shuffle(c); c=c[:50000]
open("indian-50k.txt","w").write("\n".join(c)+"\n"); print("indian:",len(c))
