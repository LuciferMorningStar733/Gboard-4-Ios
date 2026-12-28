import Foundation

/// Only consider an unconfirmed swipe immediately before another swipe.
/// No arbitrary document search. Every alternative was visible in the strip.
enum SwipeReview {
    static func pick(_ previous:String, _ choices:[SuggestionItem], next:String,
                     profile:Profile, score:(String)->Float = { gb_pair_confidence($0) }) -> String? {
        guard profile.options.revisit == true, profile.correct, profile.options.undo,
              choices.first?.word == previous, let leader=choices.first,
              Profile.allowed(previous), Profile.allowed(next),
              previous == previous.lowercased(), next == next.lowercased(),
              !profile.pins.contains(previous), profile.words[previous] == nil,
              profile.overrideForSwipe(previous) == nil,
              !profile.hasFoldedRejection(previous), profile.approvedFixes?[previous] == nil,
              profile.shortcuts?[previous] == nil else {return nil}
        let base=score(previous+" "+next)
        guard base<0.18 else {return nil}
        let options=choices.dropFirst().prefix(2).filter { candidate in
            let w=candidate.word
            return Profile.allowed(w) && w != previous && w==w.lowercased() &&
                w.first==previous.first && abs(w.count-previous.count)<=3 &&
                candidate.score<=leader.score && leader.score-candidate.score<0.48 &&
                score(w+" "+next)>=max(0.55,base+0.50)
        }
        return options.count==1 ? options.first?.word:nil
    }
}
