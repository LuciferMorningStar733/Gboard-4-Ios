import XCTest
import UIKit
@testable import GlassBoard

final class ColdMotorLookupTests: XCTestCase {
    // Independent implementation of the original per-call algorithm.
    private let geometry: [Character:CGPoint] = {
        var points=[Character:CGPoint]()
        for (y,row) in ["qwertyuiop","asdfghjkl","zxcvbnm"].enumerated() {
            for (x,c) in row.enumerated() {
                points[c]=CGPoint(x:CGFloat(x)+CGFloat([0.0,0.5,1.5][y]),y:CGFloat(y))
            }
        }
        return points
    }()
    private func old(_ token:String)->String? {
        let words=ColdRankedLiterals.sourceWords
        guard token.count>=3,token.count<=12,!words.contains(token),
              !ColdRankedLiterals.words.contains(token) else {return nil}
        let input=Array(token)
        var matches=[String](),swaps=[String]()
        for word in words where word.count==input.count {
            let target=Array(word)
            let diff=input.indices.filter{input[$0] != target[$0]}
            if diff.count==2, diff[1]==diff[0]+1, input[diff[0]]==target[diff[1]],input[diff[1]]==target[diff[0]] {swaps.append(word);continue}
            guard diff.count==1,let i=diff.first,i>0,let a=geometry[input[i]],let b=geometry[target[i]] else {continue}
            if i+1<input.count && hypot(a.x-b.x,a.y-b.y)<1.16 && (input.count>=5 || input.count==3 && !"aeiou".contains(input[i]) && !"aeiou".contains(target[i])) {matches.append(word)}
        }
        if !swaps.isEmpty {return swaps.count==1 ? swaps.first:nil}
        return matches.count==1 ? matches.first:nil
    }
    func testLookupEquivalence() {
        var samples=Set(["","a","ab","🙂","thé","TEH","123","a b","zzzzzzzzzzzzzz"])
        let letters=Array("abcdefghijklmnopqrstuvwxyz")
        for word in ColdRankedLiterals.sourceWords {
            let raw=Array(word)
            samples.insert(word)
            for i in raw.indices {
                for c in letters {
                    var x=raw;x[i]=c;samples.insert(String(x))
                }
                if i+1<raw.count {
                    var x=raw;x.swapAt(i,i+1);samples.insert(String(x))
                }
            }
        }
        samples.formUnion(ColdRankedLiterals.corrections.keys)
        let ordered=samples.sorted()
        let before=DispatchTime.now().uptimeNanoseconds
        let reference=ordered.map(old)
        let oldDuration=DispatchTime.now().uptimeNanoseconds-before
        let lookupStart=DispatchTime.now().uptimeNanoseconds
        let results=ordered.map{ColdRankedLiterals.corrections[$0]}
        let lookupDuration=DispatchTime.now().uptimeNanoseconds-lookupStart
        XCTAssertEqual(reference,results)
        print("SYNAPSE_COLD_LOOKUP samples=\(ordered.count) reference_ns=\(oldDuration) lookup_ns=\(lookupDuration)")
    }
}
