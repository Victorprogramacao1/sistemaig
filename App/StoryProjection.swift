import Foundation

/// The same projection supplies both the draft preview and the saved counters.
struct StoryEstimate:Equatable {
    static let maximum = 9_999_999_999
    let views,reach,interactions,activity,likes,shared:Int
    let next,forward,exits,back:Int

    init(views raw:Int) {
        let total = min(Self.maximum,max(0,raw))
        views = total
        // Rates from a single sample, normalized to 100 million impressions.
        // Round cumulative buckets so the detail always adds up to the total.
        func fraction(_ rate:Int) -> Int { (total * rate + 50_000_000)/100_000_000 }
        reach = fraction(94_187_298)
        interactions = fraction(394_690)
        activity = fraction(71_762)
        likes = fraction(71_762)
        shared = interactions - likes
        next = fraction(43_954_072)
        let throughForward = fraction(77_717_976)
        let throughExits = fraction(86_759_957)
        forward = throughForward - next
        exits = throughExits - throughForward
        back = fraction(87_513_455) - throughExits
    }

    static func series(first:Int,count:Int) -> [StoryEstimate] {
        guard count > 0 else { return [] }
        let initial = min(maximum,max(0,first))
        let opening = [1000,990,960,905]
        // After the first four, apply smaller, varying losses to the previous
        // Story. Appending a new Story never changes the existing prefix.
        let retention = [976,963,982,969,974]
        var current = initial
        return (0..<count).map { i in
            if i < opening.count { current = (initial * opening[i] + 500)/1000 }
            else {
                let factor = retention[(i-opening.count) % retention.count]
                let rounded = (current * factor + 500)/1000
                current = current > 1 ? min(current-1,rounded) : current
            }
            return StoryEstimate(views:current)
        }
    }

    static func parse(_ raw:String) -> Int? {
        var text = raw.lowercased().trimmingCharacters(in:.whitespacesAndNewlines)
        let thousands = text.hasSuffix("mil")
        if thousands { text = String(text.dropLast(3)).trimmingCharacters(in:.whitespaces) }
        let parts = text.components(separatedBy:",")
        guard parts.count == 1 || (thousands && parts.count == 2) else { return nil }
        let groups = parts[0].components(separatedBy:".")
        func digits(_ token:String) -> Bool {
            !token.isEmpty && token.allSatisfy { $0.isASCII && $0.isNumber }
        }
        guard groups.allSatisfy(digits),groups.dropFirst().allSatisfy({ $0.count == 3 }),
              groups.count == 1 || groups[0].count <= 3,
              let whole = Int(groups.joined()),whole <= maximum else { return nil }
        var value = thousands ? whole * 1000 : whole
        if parts.count > 1 {
            guard digits(parts[1]),parts[1].count <= 3,let extra = Int(parts[1]) else { return nil }
            value += extra * [1000,100,10,1][parts[1].count]
        }
        return value <= maximum ? value : nil
    }
}

extension Story {
    mutating func applyEstimate(_ estimate:StoryEstimate) {
        views = estimate.views
        reach = estimate.reach
        metrics.unique = reach
        interactions = estimate.interactions
        likes = estimate.likes
        replies = 0
        shared = estimate.shared
        activity = estimate.activity
        metrics.gained = 0
        metrics.visits = activity
        metrics.next = estimate.next
        metrics.forward = estimate.forward
        metrics.exits = estimate.exits
        metrics.back = estimate.back
        share = 99.9
        metrics.interactionShare = 91.7
        growth = 0
    }
}

extension Page {
    mutating func projectStories(from total:Int) {
        storyProjection = min(StoryEstimate.maximum,max(0,total))
        automaticViews = false
        refreshProjectedStories()
    }
    mutating func refreshProjectedStories() {
        guard let total = storyProjection else { return }
        let active = visibleIndices
        let estimates = StoryEstimate.series(first:total,count:active.count)
        for (index,estimate) in zip(active,estimates) {
            stories[index].applyEstimate(estimate)
        }
    }
    mutating func appendStory(_ item:Story) {
        var story = item
        if let total = storyProjection,story.archived != true,
           let estimate = StoryEstimate.series(first:total,count:visibleIndices.count+1).last {
            story.applyEstimate(estimate)
        }
        stories.append(story)
    }
    mutating func setArchived(_ archived:Bool,at i:Int) {
        guard stories.indices.contains(i) else { return }
        stories[i].archived = archived
        refreshProjectedStories()
    }
    mutating func deleteStory(at i:Int) {
        guard stories.indices.contains(i) else { return }
        stories.remove(at:i)
        refreshProjectedStories()
    }
}

// Each row owns its snapshot. A Form can request a previous row during an edit.
struct StoryPreview:Identifiable {
    let id:UUID
    let position:Int
    let image:String
    let estimate:StoryEstimate
}

extension Page {
    var initialProjectionText:String {
        let first = storyProjection ?? stories.first(where:{ $0.archived != true })?.views ?? 0
        return first > 0 ? String(first) : ""
    }

    func projectionPreview(from total:Int) -> [StoryPreview] {
        let active = activeStories
        let estimates = StoryEstimate.series(first:total,count:active.count)
        return zip(active,estimates).enumerated().map { offset,pair in
            StoryPreview(id:pair.0.id,position:offset+1,image:pair.0.image,estimate:pair.1)
        }
    }
}
