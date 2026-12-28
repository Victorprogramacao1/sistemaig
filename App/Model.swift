import Foundation

struct Template: Decodable {
    let handle, name, bio, note: String
    let posts, followers, following, views: Int
    var captions: [String]?
    var storyCounts:[Int]?
    var audienceRatio:Double?
    var viewers:[String]?
    var impressions: [Int]?
    static let embedded = Bundle.main.url(forResource:"ProfilePack",withExtension:"json")
        .flatMap { try? Data(contentsOf:$0) }.flatMap { try? JSONDecoder().decode(Template.self,from:$0) }
    static let prefix = embedded == nil ? "" : "pack2."
    static let demo = Template(handle:"diario.demo",name:"Diário de Viagem",bio:"Fotos e histórias pelo caminho 🌎",note:"Próxima viagem...",posts:6,followers:25000,following:120,views:100000)
}

struct Entry: Codable, Identifiable, Equatable {
    var id = UUID()
    var image = ""
    var title = "", caption = "", location = "", date = ""
    var views = 0, likes = 0, comments = 0, shares = 0, saves = 0
    var showViews = true, pinned = false, reel = true
    var subscriber = false, repost = false, tagged = false
    func inTab(_ tab:Int) -> Bool {
        switch tab {
        case 1: return subscriber
        case 2: return reel
        case 3: return repost
        case 4: return tagged
        default: return true
        }
    }
}
struct Page: Codable, Equatable {
    var handle = "", name = "", bio = "", note = "", category = "", link = ""
    var avatar = "", thread = "", showThread = true, showNote = true
    var dots = true, ring = false, showPanel = true, compact = true
    var posts = 0, followers = 0, following = 0, views = 0
    var postsLabel = "posts", followersLabel = "seguidores", followingLabel = "seguindo"
    var panel = "Seu painel", metric = "visualizações", period = "nos últimos 30 dias."
    var add = "Adicionar", edit = "Editar", share = "Compartilhar perfil", subscription = "Assinatura"
    var shareText = ""
    var stories = [Story]()
    var keys:[String] { items.map(\.image)+[avatar]+stories.flatMap { $0.keys } }
    var start = 10, peak = 5000, seconds = 60
    var chat = "bia_07   Cheguei ❤️\nleo_12   Manda um salve pra galera!\nju.21   Kkkkkkk 😂\ndani_32   Todo mundo on!\nteo_84   Bora 🔥\nisa_18   Boa demais essa página\ngui_42   Olha quem apareceu 👏"
    var items = [Entry]()
    var username: String { handle.trimmingCharacters(in:CharacterSet(charactersIn:" @\n")) }
    var alias: String { thread.isEmpty ? username : thread }
    var messages: [String] { chat.components(separatedBy:.newlines).filter { !$0.trimmingCharacters(in:.whitespaces).isEmpty } }
    func formatted(_ n:Int) -> String {
        let locale = Locale(identifier:"pt_BR")
        if !compact || n < 10000 { return n.formatted(.number.locale(locale)) }
        let base = n >= 999950000 ? 1000000000 : n >= 999950 ? 1000000 : 1000
        let v = Double(n)/Double(base)
        return v.formatted(.number.precision(.fractionLength(0...1)).locale(locale)) + (base == 1000 ? " mil" : base == 1000000 ? " mi" : " bi")
    }
    static func initial(_ seed:Template, prefix:String, defaults:UserDefaults?, directory:URL) -> Page {
        var p = Page()
        func text(_ key:String,_ base:String) -> String { defaults?.string(forKey:prefix+key) ?? base }
        func count(_ key:String,_ base:Int,_ global:Bool = false) -> Int {
            defaults?.object(forKey:(global ? "" : prefix)+key) as? Int ?? base
        }
        func media(_ slot:Int) -> String {
            let path = prefix+"image-\(slot).jpg"
            if defaults != nil && FileManager.default.fileExists(atPath:directory.appendingPathComponent(path).path) { return path }
            return prefix.isEmpty ? "" : "sample:\(slot)"
        }
        p.handle = text("handle",seed.handle); p.name = text("name",seed.name)
        p.bio = text("bio",seed.bio); p.note = text("note",seed.note)
        p.posts = count("posts",seed.posts); p.followers = count("followers",seed.followers)
        p.following = count("following",seed.following); p.views = count("views",seed.views)
        p.start = count("start",10,true); p.peak = count("peak",5000,true)
        p.seconds = count("seconds",60,true)
        p.avatar = media(0)
        if let viewers = seed.viewers {
            for i in 0..<3 {
                var story = Story()
                story.image = "story:"+String(i)
                story.reach = seed.storyCounts?.dropFirst(i).first ?? 0
                story.views = i == 2 ? (seed.storyCounts?.dropFirst(3).first ?? story.reach) : story.reach
                story.share = seed.audienceRatio ?? 90
                story.activity = i == 2 ? (seed.storyCounts?.dropFirst(4).first ?? 0) : 0
                if i == 2 {
                    for (j,name) in viewers.enumerated() {
                        story.people[String(j)] = Spectator(handle:name,avatar:"viewer:"+String(j),ring:[1,2,3,5].contains(j))
                    }
                }
                p.stories.append(story)
            }
        }
        if defaults != nil {
            let hasPhoto = FileManager.default.fileExists(atPath:directory.appendingPathComponent("story.jpg").path)
            if hasPhoto || defaults?.object(forKey:"storyViews") != nil {
                var prior = Story()
                if hasPhoto { prior.image = "story.jpg" }
                prior.views = count("storyViews",3000,true)
                prior.reach = prior.views
                p.stories.append(prior)
            }
        }
        for i in 0..<6 {
            var entry = Entry()
            entry.image = media(i+1)
            if entry.image.hasPrefix("sample:") {
                entry.title = seed.captions?.dropFirst(i).first ?? ""
                entry.views = seed.impressions?.dropFirst(i).first ?? 0
                entry.pinned = i < 3
            }
            p.items.append(entry)
        }
        return p
    }
}

struct Spectator:Codable,Equatable {
    var handle:String
    var avatar = ""
    var ring = false
    var liked = false
    var message = ""
}
struct Story:Codable,Identifiable,Equatable {
    var id = UUID()
    var image = "", caption = ""
    var reach = 0, views = 0, interactions = 0, activity = 0
    var likes = 0, replies = 0, shared = 0
    var share = 90.0
    var featured = false
    var people = [String:Spectator]()
    var keys:[String] { [image]+people.values.map(\.avatar) }
    func person(_ i:Int) -> Spectator {
        if let custom = people[String(i)] { return custom }
        let names = ["bia","leo","mari","isa","rafa","lu","pedro","ana","joao","ju","bruno","vivi","lara","carol","cris","enzo","arthur","nina","duda","igor","ali","rosa","alice","caio"]
        let tags = ["pb","oliveira","santos","rocha","lima","costa","silva","cz","ferreira","araujo","alves"]
        let token = names[i%names.count]+"_"+tags[(i/3)%tags.count]+String(i+1)
        return Spectator(handle:token,ring:i%3 != 0)
    }
    mutating func remove(_ i:Int) {
        guard i >= 0 && i < reach else { return }
        let last = reach-1
        if last != i { people[String(i)] = person(last) }
        people.removeValue(forKey:String(last))
        reach -= 1
    }
    mutating func boost(_ count:Int) {
        let added = max(0,count)
        reach += added
        views += added
    }
}
