import Foundation

struct Template: Decodable {
    var threads:[DMThread]?
    var notes:[DMNote]?
    var homeFeed:HomeFeed?
    let handle, name, bio, note: String
    let posts, followers, following, views: Int
    var collection:[Story]?
    var referenceStories:[Story]?
    var audiencePhotos:[Spectator]?
    var previousNote:String?
    var profileRevision:Int?
    var priorNotes:[String]?
    var priorFollowing:Int?
    var priorPanelViews:[Int]?
    var priorImpressions:[[Int]]?
    var liveName:String?
    var previousViews:[Int]?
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
    var hasCollection:Bool?, badge:Bool?
    var appliedProfileRevision:Int?
    var inboxCount:Int?
    var threads:[DMThread]?
    var notes:[DMNote]?
    var homeFeed:HomeFeed?
    var messageCount:Int {
        get { max(0,inboxCount ?? threads?.filter { $0.unread }.count ?? 1) }
        set { inboxCount = max(0,newValue) }
    }
    var automaticViews:Bool?, syncStoryPeople:Bool?
    var storyProjection:Int?, activityProjection:Int?
    var stories = [Story]()
    var activitySet:[Story]?
    var showActivitySet:Bool?
    var activityInterpolation:Bool?, activitySync:Bool?
    var keys:[String] {
        let allStories = stories + (activitySet ?? [])
        let profileKeys = items.map(\.image) + [avatar] + allStories.flatMap { $0.keys }
        return profileKeys + inboxMedia + (homeFeed?.keys ?? [])
    }
    var usesActivitySet:Bool {
        get { activitySet != nil && showActivitySet != false }
        set { showActivitySet = newValue }
    }
    // Keep the original library, including archived content and movies, independent.
    // Both the editor and the viewer use the same writable projection.
    var storyPage:Page {
        get {
            guard usesActivitySet,let set = activitySet else { return self }
            var displayed = self
            displayed.stories = set
            displayed.automaticViews = activityInterpolation ?? false
            displayed.syncStoryPeople = activitySync
            displayed.storyProjection = activityProjection
            return displayed
        }
        set {
            if usesActivitySet {
                activitySet = newValue.stories
                activityInterpolation = newValue.automaticViews
                activitySync = newValue.syncStoryPeople
                activityProjection = newValue.storyProjection
            } else {
                stories = newValue.stories
                automaticViews = newValue.automaticViews
                syncStoryPeople = newValue.syncStoryPeople
                storyProjection = newValue.storyProjection
            }
        }
    }
    var initialStoryID:UUID? {
        let visible = activeStories
        return usesActivitySet && visible.count > 1 ? visible[1].id : visible.first?.id
    }
    var liveName:String?, liveBadge:String?, liveFront:Bool?
    var liveStudio:Bool?, hideArrivals:Bool?
    var livePin:String?, liveInterval:Int?
    var steadyAudience:Bool?, varyAfterPeak:Bool?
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
        p.installCollection(seed)
        return p
    }
}

struct Spectator:Codable,Equatable {
    var handle:String
    var avatar = ""
    var ring = false
    var online:Bool?, verified:Bool?
    var liked = false
    var message = ""
}
// Both thumbnails reserve identical space for the icon, gap and side margins.
// Keep the baseline and point size fixed even when several wide digits occur in a row.
struct StoryBadgeLayout {
    let width:CGFloat
    let horizontalScale:CGFloat
    init(measured:CGFloat,scale:CGFloat) {
        let intrinsic = max(1,measured.rounded(.up))
        width = min(40*scale,intrinsic)
        horizontalScale = width/intrinsic
    }
}

struct Story:Codable,Identifiable,Equatable {
    var id = UUID()
    var image = "", caption = ""
    var reach = 0, views = 0, interactions = 0, activity = 0
    var likes = 0, replies = 0, shared = 0
    var share = 90.0
    var stats:StoryStats?
    var metrics:StoryStats {
        get { stats ?? StoryStats() }
        set { stats = newValue }
    }
    var archived:Bool?, movie:String?, age:String?, mention:String?, note:String?
    var growth:Int?, seconds:Int?
    var commentAge:String?
    var reshares:Int?
    var reshareCount:Int {
        get { max(0,reshares ?? 0) }
        set { reshares = max(0,newValue) }
    }
    static func insightNumber(_ n:Int) -> String {
        n.formatted(.number.locale(Locale(identifier:"en_US")))
    }
    var commentLines:[String] {
        (note ?? "").components(separatedBy:.newlines)
            .map { $0.trimmingCharacters(in:.whitespaces) }.filter { !$0.isEmpty }
    }
    var hasInsights:Bool {
        if views > 0 || interactions > 0 || activity > 0 || likes > 0 || replies > 0 || shared > 0 { return true }
        guard let stats else { return false }
        return stats.navigation > 0 || stats.taps > 0 || stats.gained > 0 || (stats.visits ?? 0) > 0
    }
    // Use the same text on both thumbnail widths. The tab always shows the full count.
    var thumbnailCount:String {
        let locale = Locale(identifier:"pt_BR")
        if reach < 100_000 { return reach.formatted(.number.locale(locale)) }
        let unit:(Int,String) = reach >= 999_500_000 ? (1_000_000_000," bi") :
            reach >= 999_500 ? (1_000_000," mi") : (1_000," mil")
        let value = Double(reach)/Double(unit.0)
        let decimals = value >= 100 ? 0 : 1
        return value.formatted(.number.locale(locale).precision(.fractionLength(0...decimals)))+unit.1
    }
    var featured = false
    var people = [String:Spectator]()
    var keys:[String] { [image,movie ?? ""]+people.values.map(\.avatar) }
    func person(_ i:Int) -> Spectator {
        person(i,defaults:Template.embedded?.audiencePhotos ?? [])
    }
    func person(_ i:Int,defaults:[Spectator]) -> Spectator {
        if let custom = people[String(i)] { return custom }
        if defaults.indices.contains(i) { return defaults[i] }
        let names = ["bia","leo","mari","isa","rafa","lu","pedro","ana","joao","ju","bruno","vivi","lara","carol","cris","enzo","arthur","nina","duda","igor","ali","rosa","alice","caio"]
        let tags = ["pb","oliveira","santos","rocha","lima","costa","silva","cz","ferreira","araujo","alves"]
        let token = names[i%names.count]+"_"+tags[(i/3)%tags.count]+String(i+1)
        let photo = defaults.isEmpty ? "" : defaults[i % defaults.count].avatar
        return Spectator(handle:token,avatar:photo,ring:i%3 != 0)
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

struct StoryStats: Codable,Equatable {
    var unique:Int?
    var interactionShare = 100.0
    var sticker = "", taps = 0
    var forward = 0, next = 0, exits = 0, back = 0
    var gained = 0, visits:Int?
    var men = 50.0
    var countries = "Brasil 90\nPortugal 10"
    var ages = "13–17 5\n18–24 30\n25–34 35\n35–44 20\n45+ 10"
    var navigation:Int { forward + next + exits + back }
    func groups(_ tab:Int) -> [(String,Double)] {
        if tab == 0 { return [("Homens",men),("Mulheres",100-men)] }
        return (tab == 1 ? countries : ages).components(separatedBy:.newlines).compactMap { line in
            let parts = line.split(separator:" ")
            guard parts.count > 1,let last = parts.last,
                  let n = Double(last.replacingOccurrences(of:",",with:".").replacingOccurrences(of:"%",with:"")),
                  n.isFinite,n >= 0,n <= 100 else { return nil }
            return (parts.dropLast().joined(separator:" "),n)
        }
    }
}
extension Page {
    mutating func addReferenceStories(_ examples:[Story]) {
        let existing = Set(stories.map(\.id))
        stories.insert(contentsOf:examples.filter { !existing.contains($0.id) },at:0)
    }
    var activeStories:[Story] { stories.filter { $0.archived != true } }
    // Bring only the earlier sample values forward. Preserve custom posts, media,
    // captions, counts and the independent Story libraries on every installation.
    mutating func refreshProfile(_ seed:Template) {
        guard let revision = seed.profileRevision,revision > (appliedProfileRevision ?? 0) else { return }
        appliedProfileRevision = revision
        if seed.priorNotes?.contains(note) == true { note = seed.note }
        if following == seed.priorFollowing { following = seed.following }
        if seed.priorPanelViews?.contains(views) == true { views = seed.views }
        guard let current = seed.impressions,let earlier = seed.priorImpressions else { return }
        for i in items.indices {
            let key = items[i].image
            guard key.hasPrefix("sample:"),let slot = Int(key.dropFirst(7)),slot > 0,
                  current.indices.contains(slot-1) else { continue }
            let old = items[i].views
            if earlier.contains(where:{ $0.indices.contains(slot-1) && $0[slot-1] == old }) {
                items[i].views = current[slot-1]
            }
        }
    }
    mutating func installCollection(_ seed:Template) {
        refreshProfile(seed)
        if homeFeed == nil { homeFeed = seed.homeFeed }
        else if let source = seed.homeFeed { homeFeed?.installPeople(source) }
        if threads == nil { threads = seed.threads ?? DMThread.demo }
        if notes == nil { notes = seed.notes ?? [] }
        if activitySet == nil,let set = seed.referenceStories,!set.isEmpty {
            activitySet = set
        }
        guard hasCollection != true,let collection = seed.collection,!collection.isEmpty else { return }
        for i in stories.indices where stories[i].image.hasPrefix("story:") { stories[i].archived = true }
        stories.insert(contentsOf:collection,at:0)
        hasCollection = true
        if note == seed.previousNote { note = seed.note }
        if let previous = seed.previousViews,let current = seed.impressions {
            for i in items.indices {
                let key = items[i].image
                guard key.hasPrefix("sample:"),let slot = Int(key.dropFirst(7)),previous.indices.contains(slot-1),
                      current.indices.contains(slot-1),items[i].views == previous[slot-1] else { continue }
                items[i].views = current[slot-1]
            }
        }
    }
}
extension Optional where Wrapped == String {
    var textValue:String {
        get { self ?? "" }
        set { self = newValue }
    }
}
extension Optional where Wrapped == Bool {
    var flag:Bool {
        get { self ?? false }
        set { self = newValue }
    }
}

extension Story {
    func nextLimit(_ shown:Int) -> Int {
        min(max(0,reach),max(0,shown)+100)
    }
}

extension Page {
    var autoViews:Bool {
        get { automaticViews ?? true }
        set { automaticViews = newValue }
    }
    var visibleIndices:[Int] { stories.indices.filter { stories[$0].archived != true } }

    // Round the interpolated value, never the step. Half views round up.
    static func viewSeries(first:Int,last:Int,count:Int) -> [Int] {
        guard count > 1 else { return count == 1 ? [first] : [] }
        let intervals = count - 1
        return (0...intervals).map { i in
            let weighted = first * (intervals-i) + last * i
            return (weighted + intervals/2) / intervals
        }
    }

    private mutating func assignViews(_ value:Int,at i:Int,linked:Bool) {
        stories[i].views = value
        if linked {
            if (stories[i].growth ?? 0) > 0 { stories[i].growth = 0 }
            if syncStoryPeople == true {
                stories[i].reach = value
                stories[i].metrics.unique = value
            }
        }
    }
    mutating func distributeViews() {
        if storyProjection != nil { refreshProjectedStories(); return }
        let active = visibleIndices
        guard active.count >= 3, let start = active.first, let end = active.last else { return }
        let values = Self.viewSeries(first:stories[start].views,last:stories[end].views,count:active.count)
        for (index,value) in zip(active,values) {
            assignViews(value,at:index,linked:true)
        }
    }
    mutating func setStoryViews(_ value:Int,at index:Int) {
        guard stories.indices.contains(index) else { return }
        let active = visibleIndices
        if storyProjection != nil,stories[index].archived != true {
            if index == active.first { projectStories(from:value) }
            else { stories[index].applyEstimate(StoryEstimate(views:value)) }
            return
        }
        let linked = autoViews && active.count >= 3 && stories[index].archived != true
        assignViews(max(0,value),at:index,linked:linked)
        if linked && (index == active.first || index == active.last) { distributeViews() }
    }
}

extension Page {
    func hostName(seed:Template? = Template.embedded) -> String {
        let overrideName = liveName?.trimmingCharacters(in:.whitespacesAndNewlines)
        if let overrideName,!overrideName.isEmpty { return overrideName }
        if let seed,seed.name == name,seed.handle == username,
           let title = seed.liveName,!title.isEmpty { return title }
        return name.isEmpty ? username : name
    }
    var displayBadge:String {
        get { liveBadge == "LIVE" ? "LIVE" : "Ao vivo" }
        set { liveBadge = newValue }
    }
    var fluctuates:Bool {
        get { steadyAudience != true }
        set { steadyAudience = !newValue }
    }
    var audienceLimit:Int { max(0,peak) }
    var initialAudience:Int { min(audienceLimit,max(0,start)) }
    var peakTime:Int { max(1,seconds) }
}

struct LiveMessage:Identifiable {
    let id = UUID()
    let user:String
    let text:String
    let host:Bool
    let avatar:String
    let joined:Bool
    init(_ line:String,author:String? = nil,avatar:String = "",joined:Bool = false) {
        self.avatar = avatar
        self.joined = joined
        host = author != nil
        let parts = line.split(maxSplits:1,whereSeparator:{ $0.isWhitespace })
        user = author ?? (parts.count == 2 ? String(parts[0]) : "")
        text = (host || parts.count < 2) ? line : String(parts[1]).trimmingCharacters(in:.whitespaces)
    }
}

struct LiveChat {
    var rows:[LiveMessage] = []
    var pinned:LiveMessage?
    var sent = 0
    mutating func add(_ line:String,author:String? = nil,avatar:String = "",joined:Bool = false) {
        let clean = line.trimmingCharacters(in:.whitespacesAndNewlines)
        guard !clean.isEmpty else { return }
        rows.append(LiveMessage(clean,author:author,avatar:avatar,joined:joined))
        if rows.count > 50 { rows.removeFirst(rows.count-50) }
        if !joined { sent += 1 }
    }
}

extension Page {
    var studio:Bool { liveStudio == true }
    func arrival(at seconds:Int,current:Int) -> Spectator? {
        guard !studio,hideArrivals != true,current > 0 else { return nil }
        let source = activeStories.first ?? Story()
        let size = min(current,100)
        let index = (min(2,size-1)+seconds/5) % size
        return source.person(index)
    }
}

extension Page {
    var pinText:String {
        get { livePin ?? "O que vocês querem ver na Live de hoje?" }
        set { livePin = newValue }
    }
    var chatInterval:Int {
        get { min(10,max(1,liveInterval ?? 2)) }
        set { liveInterval = min(10,max(1,newValue)) }
    }
    func chatAvatar(_ user:String) -> String {
        guard let story = activeStories.first,!user.isEmpty else { return "" }
        if let exact = story.people.values.first(where:{ $0.handle == user }) {
            return exact.avatar
        }
        let photos = story.people.keys.sorted().compactMap { story.people[$0]?.avatar }.filter { !$0.isEmpty }
        guard !photos.isEmpty else { return "" }
        let index = user.utf8.reduce(0) { ($0*31 + Int($1)) % photos.count }
        return photos[index]
    }
}

extension LiveChat {
    mutating func setPin(page:Page) {
        let text = page.pinText.trimmingCharacters(in:.whitespacesAndNewlines)
        pinned = text.isEmpty ? nil : LiveMessage(text,author:page.username,avatar:page.avatar)
    }
    mutating func appendEvents(at time:Int,page:Page,arrival:Spectator? = nil) {
        if let guest = arrival {
            add(guest.handle+" entrou",avatar:guest.avatar,joined:true)
        }
        let lines = page.messages
        guard time > 0,time % page.chatInterval == 0,!lines.isEmpty else { return }
        let line = lines[(time/page.chatInterval-1) % lines.count]
        let user = LiveMessage(line).user
        add(line,avatar:page.chatAvatar(user))
    }
}

// One trajectory per Live. Randomness belongs to the clock, never to a view redraw.
struct LiveAudience {
    private(set) var elapsed = -1
    private(set) var current = 0
    private(set) var highest = 0
    private var position = 0.0
    private var nextDip = 0
    private var nextNotice = 0

    @discardableResult
    mutating func advance(to second:Int,page:Page) -> Spectator? {
        guard second > elapsed else { return nil }
        let previous = current
        let oldTime = elapsed
        let start = page.initialAudience
        let peak = page.audienceLimit
        let deadline = page.peakTime
        let span = Double(peak-start)
        let progress = min(1,Double(second)/Double(deadline))
        elapsed = second

        if second == 0 {
            position = Double(start)
            nextDip = min(max(2,deadline/2),Int.random(in:3...7))
        } else if second >= deadline {
            // Show the exact peak on the first tick that reaches or crosses the deadline.
            if oldTime < deadline || !page.fluctuates || page.varyAfterPeak != true || peak < 2 {
                position = Double(peak)
            } else {
                let band = max(1,Double(peak)*0.035)
                let change = max(1,Double(peak)*Double.random(in:0.001...0.007))
                let direction = position >= Double(peak)-0.5 || Bool.random() ? -1.0 : 1.0
                position = min(Double(peak),max(Double(peak)-band,position+direction*change))
            }
        } else if !page.fluctuates || start == peak {
            position = Double(start) + floor(span*progress)
        } else {
            // Slightly faster at first. Correct drift gradually instead of jumping back after a dip.
            let trend = Double(start) + span * progress * (1 + 0.32*(1-progress))
            let rate = span/Double(deadline)
            let remaining = deadline-second
            if second-oldTime > 2 || oldTime < 0 {
                position = trend
                nextDip = second + Int.random(in:3...7)
            } else if second >= nextDip && remaining >= 2 && position >= 1 {
                let churn = position * Double.random(in:0.003...0.014)
                let loss = max(1,min(churn,rate*1.2 + position*0.002))
                position -= loss
                nextDip = second + Int.random(in:4...9)
            } else if remaining <= 2 {
                let fraction = 1.0 / Double(remaining+1)
                position += (Double(peak)-position) * fraction * Double.random(in:0.90...1.10)
            } else {
                let slope = rate*(1.32-0.64*progress)
                let correction = (trend-position-slope)*0.36
                let gain = slope*Double.random(in:0.46...1.58) + correction
                position += max(slope*0.12,gain)
            }
            position = min(Double(peak-1),max(0,position))
        }
        current = max(0,min(peak,Int(position.rounded())))
        highest = max(highest,current)
        guard current > previous,second >= nextNotice else { return nil }
        nextNotice = second + Int.random(in:6...12)
        return page.arrival(at:second,current:current)
    }
}

struct DMNote: Codable, Identifiable, Equatable {
    var id = UUID()
    var name = "", avatar = "", text = ""
}

struct DMLine: Codable, Identifiable, Equatable {
    var id = UUID()
    var text = "", stamp = "", photo = "", audio = ""
    var mine = true, separate = false
    var summary:String {
        if !audio.isEmpty { return "Mensagem de voz" }
        return text.isEmpty ? "Foto" : text
    }
    var isEmoji:Bool {
        text.count == 1 && text.unicodeScalars.contains {
            $0.properties.isEmojiPresentation || $0.value == 0xfe0f || ($0.properties.isEmoji && $0.value > 0x2000)
        }
    }
    func joins(_ prior:DMLine) -> Bool {
        mine == prior.mine && !separate && stamp.isEmpty && !isEmoji && !prior.isEmoji &&
        photo.isEmpty && prior.photo.isEmpty && audio.isEmpty && prior.audio.isEmpty
    }
}

struct DMThread: Codable, Identifiable, Equatable {
    var id = UUID()
    var name = "", avatar = "", subtitle = "Conversa comercial"
    var preview = "", age = "", label = "", seen = ""
    var folder = 1, ring = 0
    var unread = false, verified = false, online = false, tagDot = true
    var lines = [DMLine]()
    static var demo:[DMThread] {
        [DMThread(name:"cafe.demo",preview:"Online agora",seen:"Visto há 1 h",ring:1,online:true,
                  lines:[DMLine(text:"Boa tarde!"),DMLine(text:"Tem mesa para hoje?"),
                         DMLine(text:"Sim, até as 18h.",stamp:"ONTEM, 20:04",mine:false),
                         DMLine(text:"🤝",stamp:"01:27")]),
         DMThread(name:"viagens.demo",preview:"Enviou um story",age:"8 h",ring:2,unread:true),
         DMThread(name:"Ateliê da Serra",preview:"Online ontem",folder:2,verified:true)]
    }
    mutating func save(_ line:DMLine) {
        if let index = lines.firstIndex(where: { $0.id == line.id }) { lines[index] = line }
        else { lines.append(line); seen = "" }
        if lines.last?.id == line.id { preview = line.summary; age = "" }
    }
    mutating func remove(_ line:DMLine) {
        let last = lines.last?.id == line.id
        lines.removeAll { $0.id == line.id }
        if last { preview = lines.last?.summary ?? ""; age = ""; seen = "" }
    }
}

extension Page {
    var inbox:[DMThread] { threads ?? [] }
    var inboxMedia:[String] {
        var files = (notes ?? []).map(\.avatar)
        for thread in inbox {
            files.append(thread.avatar)
            for line in thread.lines { files += [line.photo,line.audio] }
        }
        return files
    }
    func filtered(_ folder:Int) -> [DMThread] {
        inbox.filter { folder == 0 ? $0.folder != 3 : $0.folder == folder }
    }
    mutating func put(_ thread:DMThread,first:Bool = false) {
        var list = inbox
        let old = list.firstIndex { $0.id == thread.id }
        if (old.map { list[$0].unread } ?? false) != thread.unread { inboxCount = nil }
        if let old,!first { list[old] = thread }
        else {
            if let old { list.remove(at:old) }
            list.insert(thread,at:0)
        }
        threads = list
    }
    mutating func deleteThread(_ id:UUID) {
        if inbox.contains(where:{ $0.id == id && $0.unread }) { inboxCount = nil }
        threads?.removeAll { $0.id == id }
    }
}
