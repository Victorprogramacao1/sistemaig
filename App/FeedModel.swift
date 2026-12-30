import Foundation

struct FeedPerson: Codable, Equatable, Identifiable {
    var id = UUID()
    var name = "", avatar = "", detail = ""
    var following = false, hidden = false
}
struct FeedReply: Codable, Equatable, Identifiable {
    var id = UUID()
    var author:String, text:String
    var liked = false
}
struct FeedPost: Codable, Equatable, Identifiable {
    var id = UUID()
    var author = "", avatar = "", subtitle = "", image = "", second = ""
    var caption = "", age = "", likedBy = "", faces = ""
    var verified = false, ring = false, music = false, explicit = false
    var canFollow = false, following = false
    var likes = 0, comments = 0, reposts = 0, shares = 0
    var liked = false, reposted = false, saved = false
    var showRepost = true
    var replies:[FeedReply] = []

    mutating func toggleLike() {
        liked.toggle()
        likes = max(0,likes + (liked ? 1 : -1))
    }
    mutating func toggleRepost() {
        reposted.toggle()
        reposts = max(0,reposts + (reposted ? 1 : -1))
    }
    mutating func reply(_ text:String,as author:String) {
        let clean = text.trimmingCharacters(in:.whitespacesAndNewlines)
        guard !clean.isEmpty else { return }
        replies.append(FeedReply(author:author,text:clean))
        comments += 1
    }
    mutating func removeReply(_ id:UUID) {
        guard replies.contains(where:{ $0.id == id }) else { return }
        replies.removeAll { $0.id == id }
        comments = max(0,comments-1)
    }
}

struct HomeFeed: Codable, Equatable {
    var posts = [FeedPost]()
    var people = [FeedPerson]()
    var suggestions = [FeedPerson]()
    var keys:[String] {
        let media = posts.flatMap { [$0.avatar,$0.image,$0.second,$0.faces] }
        return media + people.map(\.avatar) + suggestions.map(\.avatar)
    }
}
extension Page {
    var scrollingFeed:HomeFeed {
        get { homeFeed ?? HomeFeed() }
        set { homeFeed = newValue }
    }
    mutating func sharePost(_ id:UUID,photo:String,to recipient:UUID) {
        guard let i = homeFeed?.posts.firstIndex(where:{ $0.id == id }),
              let post = homeFeed?.posts[i],
              var thread = inbox.first(where:{ $0.id == recipient }),
              !photo.isEmpty,photo == post.image || photo == post.second else { return }
        thread.save(DMLine(text:"@"+post.author,photo:photo))
        put(thread,first:true)
        homeFeed?.posts[i].shares += 1
    }
}
