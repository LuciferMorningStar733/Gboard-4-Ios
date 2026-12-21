#pragma once
#include <sstream>
#include <unordered_map>
#include <cmath>
#include <string>
namespace glassboard {
// Small authored messaging register. Interpolate with the larger general prior.
// Counts stay immutable and never incorporate document text.
class Conversation {
    struct Row { int total=0; std::unordered_map<std::string,int> next; };
    std::unordered_map<std::string,Row> rows;
public:
    Conversation(){
        std::istringstream lines(R"(let me know when you reach home
let me know if you need anything
let me check and get back to you
i will call you back in a minute
i will send it to you tonight
can you send me the link
can you send me the screenshot
could you please share the details
please share your location with me
i am on my way home
on my way to the office
i am running late today
i am working from home today
are you free for a call
are you coming to the office tomorrow
what time are you leaving
where are you right now
did you get my message
i got your message thanks
thanks for the update
thanks for letting me know
i have a meeting in the morning
i have a question about the payment
payment is still pending
please check your email
send me the tracking number
send me a screenshot of the error
i just updated the app
download the latest version of the app
check for updates in settings
the keyboard keeps switching back
my phone is charging slowly
the battery life is good
turn on mobile data
check the internet connection
the app keeps crashing
i need to reset my password
i need to check the price
i paid using upi
i will be there in ten minutes
see you at the metro station
see you tomorrow morning
what are you doing tonight
do you want to grab lunch
i love this song
that sounds good to me
i think we should try again
i think it works now
i have no idea
i don't know what happened
this is my favourite colour
how much does it cost
thank you so much
can we talk later
please call me when you are free
sorry i missed your call
i will be back soon
i just got home
kya kar rahe ho
kya kar raha hai
kya haal hai bhai
haan bhai kal milte hain
kal office jaana hai
ghar ja raha hoon
ghar pe ho kya
abhi meeting mein hoon
chai pe milte hain
metro se aa raha hoon
aaj traffic bahut hai
bhai payment ho gaya
kal ka plan kya hai
jaldi aa ja yaar
mujhe nahi pata
i need to know
i want to check
i am going to be late
i am not sure
i am on my way
i have to go now
i don't think so
i don't know yet
i will let you know
i will call you later
i will check it now
i will send you the details
i can do that
i have been trying to
can you please check
can you help me
can you tell me
can you share the link
can we meet tomorrow
can we do it later
do you have time
do you know how to
how are you doing
how is it going
how do i change the settings
what do you think
what is the price
what are you doing
when will you be back
where are you going
are you available today
are you sure about that
let me know if you need help
let me know what you think
please let me know
please send me the location
thank you for your help
thank you so much
thanks for your time
have a good day
good morning everyone
good night see you tomorrow
no problem at all
that makes sense
that sounds great
it's working now
it's not working
it works fine now
i just tried it
i just got back
the latest update is available
can you check this
check the price of the phone
my laptop is running slow
the keyboard is still lagging
try again in a few minutes
send me a message
see you soon
see you tomorrow
i will be there soon
i am at the office
in the morning
on the way home
at the moment
by the way
a little bit better
as soon as possible
for the first time
i have to work tomorrow
i was thinking about it
kal milte hain bhai
kya kar rahe ho
main ghar ja raha hoon
haan theek hai
kaise ho bhai
aaj kya plan hai
abhi aa raha hoon
)");
        std::string line;
        while(std::getline(lines,line)){
            std::istringstream words(line);
            std::string a,b,c;
            while(words>>c){
                auto add=[&](const std::string& key){auto& r=rows[key];r.total++;r.next[c]++;};
                if(!b.empty())add(b);
                if(!a.empty())add(a+" "+b);
                a=b;b=c;
            }
        }
    }
    template<class F> void each(const std::string& context,F take) const {
        auto it=rows.find(context);
        if(it!=rows.end())for(const auto& item:it->second.next)
            take(item.first, float(item.second)/(it->second.total+1.f));
    }
    float bonus(const std::string& history,const std::string& last,const std::string& word)const{
        auto probability=[&](const std::string& key){
            auto it=rows.find(key);
            if(it==rows.end())return 0.f;
            auto p=it->second.next.find(word);
            return p==it->second.next.end()?0.f:p->second/(it->second.total+2.f);
        };
        return std::log1p(1.5f*probability(last)+(history!=last?5.f*probability(history):0.f));
    }
    static const Conversation& shared(){static const Conversation model;return model;}
};
}
