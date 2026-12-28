import Foundation

struct Template: Decodable {
    let handle, name, bio, note: String
    let posts, followers, following, views: Int
    var captions: [String]?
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
    var story = "", storyText = "", storyViews = 3000, storyLikes = 0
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
        p.seconds = count("seconds",60,true); p.storyViews = count("storyViews",3000,true)
        p.avatar = media(0)
        if defaults != nil && FileManager.default.fileExists(atPath:directory.appendingPathComponent("story.jpg").path) { p.story = "story.jpg" }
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
