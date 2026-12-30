import Foundation
let testName = UUID().uuidString
let defaults = UserDefaults(suiteName:testName)!
defer { defaults.removePersistentDomain(forName:testName) }
let seed = Template(handle:"teste",name:"Teste",bio:"Bio",note:"Nota",posts:100,followers:10000,following:10,views:30000,captions:["Título"],impressions:[7000])
defaults.set(123456,forKey:"pack2.followers")
defaults.set("Perfil atualizado",forKey:"pack2.name")
defaults.set(777,forKey:"storyViews")
var p = Page.initial(seed,prefix:"pack2.",defaults:defaults,directory:FileManager.default.temporaryDirectory)
precondition(p.followers == 123456 && p.name == "Perfil atualizado" && p.stories.last?.views == 777)
precondition(p.items.count == 6 && p.items[0].title == "Título" && p.items[0].views == 7000)
p.items[0].views = 19876
p.items[0].tagged = true
p.items[0].image = "photo.jpg"
p.items.swapAt(0,3)
p.items.remove(at:5)
p.items.append(Entry())
p.chat = "\n   "
p.handle = "@exemplo"
p.period = "7 dias"
p.stories[0].caption = "Texto"
precondition(p.items.filter { $0.inTab(4) }.count == 1 && p.items[3].views == 19876)
precondition(p.messages.isEmpty && p.alias == "exemplo")
precondition(p.formatted(25000).hasSuffix(" mil"))
p.compact = false
precondition(!p.formatted(25000).contains("mil"))
let saved = try JSONEncoder().encode(p)
let restored = try JSONDecoder().decode(Page.self,from:saved)
precondition(restored == p)
let reset = Page.initial(seed,prefix:"pack2.",defaults:nil,directory:FileManager.default.temporaryDirectory)
precondition(reset.name == seed.name && reset.followers == seed.followers && reset.items[0].views == 7000)
print("Profile tests passed")
var testStory = Story()
testStory.reach = 128
testStory.views = 177
testStory.people["0"] = Spectator(handle:"teste")
testStory.remove(0)
precondition(testStory.reach == 127 && testStory.person(0).handle != "teste")
testStory.boost(50)
precondition(testStory.reach == 177 && testStory.views == 227)
let json = try JSONEncoder().encode(testStory)
let copy = try JSONDecoder().decode(Story.self,from:json)
precondition(copy == testStory)
print("Story tests passed")
var collection = seed
var extra = Story()
extra.movie = "sim-sample.mov"
extra.metrics.forward = 40
extra.metrics.back = 10
extra.metrics.unique = 100
extra.metrics.countries = "País teste 68,5%\nOutro 31,5"
precondition(extra.metrics.navigation == 50)
precondition(extra.metrics.groups(1).first?.1 == 68.5)
precondition(extra.keys.contains("sim-sample.mov"))
collection.collection = [extra]
p.installCollection(collection)
p.installCollection(collection)
precondition(p.activeStories.first?.id == extra.id && p.activeStories.count == 2)
precondition(p.activeStories.last?.caption == "Texto")
let encoded = try JSONEncoder().encode(p)
let decoded = try JSONDecoder().decode(Page.self,from:encoded)
precondition(decoded == p && decoded.stories[0].metrics.unique == 100)
print("Collection and insight tests passed")
var large = Story()
large.reach = 9_999_999_999
precondition(large.nextLimit(0) == 100 && large.nextLimit(100) == 200)
precondition(large.nextLimit(large.reach-3) == large.reach)
precondition(!large.person(large.reach-1).handle.isEmpty)
large.reach = 0
precondition(large.nextLimit(100) == 0)
print("Large audience tests passed")

var sequencePage = Page()
sequencePage.stories = (0..<6).map { _ in Story() }
sequencePage.stories[1].archived = true
sequencePage.stories[1].views = 88
sequencePage.stories[0].growth = 1
sequencePage.stories[3].reach = 17
sequencePage.stories[3].metrics.unique = 15
sequencePage.stories[3].likes = 2
sequencePage.setStoryViews(2000,at:0)
sequencePage.setStoryViews(54,at:5)
precondition(sequencePage.activeStories.map(\.views) == [2000,1514,1027,541,54])
precondition(sequencePage.stories[0].growth == 0 && sequencePage.stories[1].views == 88)
precondition(sequencePage.stories[3].reach == 17 && sequencePage.stories[3].metrics.unique == 15)
sequencePage.setStoryViews(900,at:3)
precondition(sequencePage.stories[3].views == 900)
sequencePage.autoViews = false
sequencePage.setStoryViews(1000,at:0)
precondition(sequencePage.stories[3].views == 900)
sequencePage.autoViews = true
sequencePage.syncStoryPeople = true
sequencePage.distributeViews()
precondition(sequencePage.activeStories.allSatisfy { $0.views == $0.reach && $0.views == $0.metrics.unique })
precondition(sequencePage.stories[3].likes == 2 && sequencePage.stories[1].views == 88)
let savedSequence = try JSONEncoder().encode(sequencePage)
let reloadedSequence = try JSONDecoder().decode(Page.self,from:savedSequence)
precondition(reloadedSequence == sequencePage)
precondition(Page.viewSeries(first:7,last:5,count:0).isEmpty)
precondition(Page.viewSeries(first:7,last:5,count:1) == [7])
precondition(Page.viewSeries(first:7,last:5,count:2) == [7,5])
for (a,b) in [(0,0),(1,0),(1,99),(9999999999,0),(69,69),(2000,54)] {
    for n in 3...100 {
        let values = Page.viewSeries(first:a,last:b,count:n)
        precondition(values.first == a && values.last == b)
        let gaps = zip(values,values.dropFirst()).map { pair in pair.0 - pair.1 }
        precondition(gaps.max()! - gaps.min()! <= 1)
        precondition(gaps.allSatisfy { a >= b ? $0 >= 0 : $0 <= 0 })
    }
}
print("Story distribution tests passed")

var host = Page()
var privateSeed = seed
privateSeed.liveName = "Teste de título"
host.name = seed.name
host.handle = seed.handle
precondition(host.hostName(seed:privateSeed) == "Teste de título")
host.name = "Nome editado"
precondition(host.hostName(seed:privateSeed) == "Nome editado")
host.liveName = " Canal "
precondition(host.hostName(seed:nil) == "Canal")
precondition(host.displayBadge == "Ao vivo")
host.displayBadge = "LIVE"
host.start = 20
host.peak = 100
host.seconds = 4
var linearPage = host
linearPage.fluctuates = false
var linearAudience = LiveAudience()
linearAudience.advance(to:0,page:linearPage)
precondition(linearAudience.current == 20)
linearAudience.advance(to:2,page:linearPage)
precondition(linearAudience.current == 60)
linearAudience.advance(to:5,page:linearPage)
precondition(linearAudience.current == 100)
let hostData = try JSONEncoder().encode(host)
let hostCopy = try JSONDecoder().decode(Page.self,from:hostData)
precondition(hostCopy == host && hostCopy.displayBadge == "LIVE")
var liveChat = LiveChat()
liveChat.add("  ")
liveChat.add("teste   Olá mundo")
precondition(liveChat.sent == 1 && liveChat.rows.first?.text == "Olá mundo")
liveChat.pinned = liveChat.rows.first
for i in 0..<60 { liveChat.add("Mensagem \(i)",author:"Canal") }
precondition(liveChat.rows.count == 50 && liveChat.pinned?.user == "teste" && liveChat.rows.last?.host == true)
print("Live tests passed")
var watching = Page()
watching.start = 4
watching.peak = 40
watching.seconds = 30
var source = Story()
source.people["2"] = Spectator(handle:"visitante",avatar:"photo.jpg")
watching.stories = [source]
var visitors = LiveAudience()
let firstGuest = visitors.advance(to:0,page:watching)
precondition(!watching.studio && firstGuest?.handle == "visitante" && firstGuest?.avatar == "photo.jpg")
precondition(visitors.advance(to:0,page:watching) == nil && visitors.current == 4)
watching.liveStudio = true
precondition(watching.arrival(at:0,current:4) == nil)
watching.liveStudio = false
watching.hideArrivals = true
precondition(watching.arrival(at:0,current:4) == nil)
watching.hideArrivals = false
watching.start = 0
precondition(watching.arrival(at:0,current:0) == nil)
let previousHost = try JSONDecoder().decode(Page.self,from:hostData)
precondition(!previousHost.studio)
print("Viewer layout and arrival tests passed")
watching.liveStudio = true
watching.hideArrivals = true
let settingsData = try JSONEncoder().encode(watching)
let settingsPage = try JSONDecoder().decode(Page.self,from:settingsData)
precondition(settingsPage == watching && settingsPage.studio)
print("Live preferences tests passed")

var streamPage = Page()
streamPage.handle = "local"
streamPage.avatar = "host.jpg"
streamPage.chat = "visitante  Oi!\nperfil  Pergunta?"
streamPage.stories = [source]
streamPage.pinText = "Mensagem fixa"
streamPage.chatInterval = 2
var streamChat = LiveChat()
var streamAudience = LiveAudience()
streamChat.setPin(page:streamPage)
for t in 0...4 { streamChat.appendEvents(at:t,page:streamPage,arrival:streamAudience.advance(to:t,page:streamPage)) }
precondition(streamChat.rows.count == 3 && streamChat.sent == 2)
precondition(streamChat.rows.first?.joined == true)
precondition(streamChat.rows[1].avatar == "photo.jpg" && streamChat.rows[1].text == "Oi!")
precondition(streamChat.pinned?.user == "local" && streamChat.pinned?.text == "Mensagem fixa")
streamPage.chatInterval = 0
precondition(streamPage.chatInterval == 1)
for t in 5...105 { streamChat.appendEvents(at:t,page:streamPage,arrival:streamAudience.advance(to:t,page:streamPage)) }
precondition(streamChat.rows.count == 50 && streamChat.pinned?.text == "Mensagem fixa")
streamPage.pinText = " "
streamChat.setPin(page:streamPage)
precondition(streamChat.pinned == nil)
streamPage.chatInterval = 20
precondition(streamPage.chatInterval == 10)
let streamData = try JSONEncoder().encode(streamPage)
let updatedStream = try JSONDecoder().decode(Page.self,from:streamData)
precondition(updatedStream == streamPage)
print("Scrolling live chat model tests passed")

precondition(previousHost.fluctuates && previousHost.varyAfterPeak != true)
var crowdPage = Page()
crowdPage.start = 10
crowdPage.peak = 5000
crowdPage.seconds = 60
for run in 0..<100 {
    var crowd = LiveAudience()
    var lastNotice = -10
    var dips = 0
    for t in 0...65 {
        let old = crowd.current
        let notice = crowd.advance(to:t,page:crowdPage)
        let value = crowd.current
        if run == 0 && (t < 15 || t >= 56) { print("Audience sample",t,value) }
        if t == 0 { precondition(value == 10) }
        if t < 60 { precondition((0..<5000).contains(value)) }
        else { precondition(value == 5000 && crowd.highest == 5000) }
        if value < old { dips += 1 }
        if notice != nil {
            precondition(value > old && t-lastNotice >= 6)
            lastNotice = t
        }
        let duplicate = crowd.advance(to:t,page:crowdPage)
        precondition(duplicate == nil && crowd.current == value)
    }
    precondition(dips >= 5)
}
crowdPage.varyAfterPeak = true
let crowdData = try JSONEncoder().encode(crowdPage)
let restoredCrowd = try JSONDecoder().decode(Page.self,from:crowdData)
precondition(restoredCrowd == crowdPage && restoredCrowd.fluctuates)
var resumed = LiveAudience()
resumed.advance(to:0,page:restoredCrowd)
resumed.advance(to:65,page:restoredCrowd)
precondition(resumed.current == 5000)
for t in 66...500 {
    resumed.advance(to:t,page:restoredCrowd)
    if t == 66 { precondition(resumed.current < 5000) }
    precondition((4825...5000).contains(resumed.current) && resumed.highest == 5000)
}
for (initial,limit,delay) in [(50,20,0),(0,0,5),(0,1,25),(2,3,200),(5,12,5),(0,900000,1)] {
    crowdPage.start = initial
    crowdPage.peak = limit
    crowdPage.seconds = delay
    var small = LiveAudience()
    for t in 0...max(1,delay) {
        small.advance(to:t,page:crowdPage)
        precondition((0...limit).contains(small.current))
        if t == 0 { precondition(small.current == min(limit,initial)) }
        if initial < limit && t < delay { precondition(small.current < limit) }
    }
    precondition(small.current == limit && small.highest == limit)
}
print("Live audience tests passed")

var previewStory = Story()
for (amount,expected) in [(0,"0"),(409,"409"),(428,"428"),(5800,"5.800"),(16054,"16.054"),(99999,"99.999"),(100000,"100 mil"),(1500000,"1,5 mi")] {
    previewStory.reach = amount
    precondition(previewStory.thumbnailCount == expected && !previewStory.hasInsights)
}
previewStory.reach = 5800
previewStory.metrics.unique = 5800
precondition(!previewStory.hasInsights)
previewStory.views = 1
precondition(previewStory.hasInsights)
previewStory.views = 0
previewStory.interactions = 1
precondition(previewStory.hasInsights)
previewStory.interactions = 0
previewStory.metrics.forward = 1
precondition(previewStory.hasInsights)
previewStory.note = " 😂😂 \n\n Outro comentário"
previewStory.commentAge = "20 min"
let previewData = try JSONEncoder().encode(previewStory)
let previewCopy = try JSONDecoder().decode(Story.self,from:previewData)
precondition(previewCopy.commentAge == "20 min" && previewCopy.commentLines == ["😂😂","Outro comentário"])
previewStory.note = " \n "
precondition(previewStory.commentLines.isEmpty)
print("Story count, pending insights and comment tests passed")

#if canImport(AppKit)
import AppKit
for width:CGFloat in [375,390,430] {
    let scale = width / 430
    let font = NSFont.systemFont(ofSize:12*scale,weight:.regular)
    for amount in [409,428,5800,16054,88888,99999,100000,999499,999500,1500000] {
        previewStory.reach = amount
        let textWidth = (previewStory.thumbnailCount as NSString).size(withAttributes:[.font:font]).width
        let layout = StoryBadgeLayout(measured:textWidth,scale:scale)
        let totalWidth = 13.5*scale + layout.width
        if width == 430 { print("Badge width",previewStory.thumbnailCount,totalWidth,layout.horizontalScale) }
        precondition(totalWidth <= 56*scale && layout.horizontalScale >= 0.80, "Badge overflow at \(amount), \(width), \(textWidth)")
        if amount <= 5800 { precondition(layout.horizontalScale == 1) }
    }
}
print("Story badge width tests passed")
#endif

var reportSample = Story()
reportSample.reach = 3080
reportSample.views = 3484
precondition(reportSample.thumbnailCount == "3.080" && Story.insightNumber(reportSample.views) == "3,484")
precondition(reportSample.reshareCount == 0)
reportSample.reshareCount = 3
let guestPool = [Spectator(handle:"exemplo",avatar:"portrait:0",ring:true)]
precondition(reportSample.person(0,defaults:guestPool) == guestPool[0])
precondition(reportSample.person(5000,defaults:guestPool).avatar == "portrait:0")
reportSample.people["0"] = Spectator(handle:"editado",avatar:"personal.jpg")
precondition(reportSample.person(0,defaults:guestPool).avatar == "personal.jpg")
var samplePage = Page()
let original = Story()
samplePage.stories = [original]
samplePage.addReferenceStories([reportSample])
samplePage.stories[0].note = "Comentário salvo"
samplePage.addReferenceStories([reportSample])
precondition(samplePage.stories.count == 2 && samplePage.stories.last == original)
let sampleEncoded = try JSONEncoder().encode(samplePage)
let sampleReloaded = try JSONDecoder().decode(Page.self,from:sampleEncoded)
precondition(sampleReloaded.stories.first?.reshareCount == 3 && sampleReloaded.stories.first?.note == "Comentário salvo")
print("Story reference, number formats, reshares and photo fallback tests passed")

var withSet = seed
var activityExamples = (0..<4).map { _ in Story() }
for i in activityExamples.indices {
    activityExamples[i].reach = [4297,4080,747,324][i]
}
activityExamples[1].reshareCount = 3
activityExamples[1].note = "Comentário"
withSet.referenceStories = activityExamples
var upgraded = Page()
upgraded.hasCollection = true
var savedStory = Story()
savedStory.image = "sim-previous.jpg"
savedStory.movie = "sim-previous.mov"
savedStory.reach = 5800
upgraded.stories = [savedStory]
upgraded.installCollection(withSet)
precondition(upgraded.usesActivitySet && upgraded.storyPage.initialStoryID == activityExamples[1].id)
precondition(upgraded.storyPage.activeStories.map(\.thumbnailCount) == ["4.297","4.080","747","324"])
precondition(upgraded.storyPage.stories[1].reshareCount == 3)
upgraded.storyPage.stories[1].reach = 4012
upgraded.storyPage.stories[1].image = "sim-activity.jpg"
upgraded.storyPage.stories[1].note = "Salvo"
upgraded.storyPage.autoViews = false
upgraded.usesActivitySet = false
precondition(upgraded.storyPage.stories == [savedStory] && upgraded.autoViews)
precondition(upgraded.keys.contains("sim-activity.jpg") && upgraded.keys.contains("sim-previous.mov"))
upgraded.storyPage.stories[0].reach = 5900
let persisted = try JSONEncoder().encode(upgraded)
var reopened = try JSONDecoder().decode(Page.self,from:persisted)
reopened.installCollection(withSet)
precondition(!reopened.usesActivitySet && reopened.storyPage.stories[0].reach == 5900)
reopened.usesActivitySet = true
precondition(reopened.storyPage.stories[1].reach == 4012 && reopened.storyPage.stories[1].note == "Salvo")
reopened.storyPage.stories.removeAll()
reopened.installCollection(withSet)
precondition(reopened.storyPage.initialStoryID == nil && reopened.stories.count == 1)
print("Direct audience opening and separate Story library tests passed")

var homeSeed = seed
homeSeed.profileRevision = 1
homeSeed.priorNotes = ["Nota anterior"]
homeSeed.priorFollowing = 41
homeSeed.priorPanelViews = [9000]
homeSeed.priorImpressions = [[10,20,30,40,50,60]]
homeSeed.impressions = [110,120,130,140,150,160]
var homePage = Page()
homePage.hasCollection = true
homePage.note = "Nota anterior"
homePage.following = 41
homePage.views = 9000
homePage.items = [Entry(image:"sample:5",views:50),Entry(image:"sample:3",views:404),Entry(image:"custom.jpg",views:60)]
homePage.stories = [savedStory]
homePage.installCollection(homeSeed)
precondition(homePage.note == homeSeed.note && homePage.following == homeSeed.following && homePage.views == homeSeed.views)
precondition(homePage.items.map(\.views) == [150,404,60])
precondition(homePage.stories == [savedStory] && homePage.messageCount == 1)
homePage.note = "Nota anterior"
homePage.following = 41
homePage.messageCount = 0
let homeData = try JSONEncoder().encode(homePage)
var homeReload = try JSONDecoder().decode(Page.self,from:homeData)
homeReload.installCollection(homeSeed)
precondition(homeReload == homePage && homeReload.messageCount == 0)
precondition(homePage.formatted(2200000) == "2,2 mi" && homePage.formatted(11500) == "11,5 mil")
print("Profile revision, local edits and notification tests passed")

var legacy = Page()
legacy.hasCollection = true
legacy.stories = [savedStory]
let legacyJSON = try JSONEncoder().encode(legacy)
var dm = try JSONDecoder().decode(Page.self,from:legacyJSON)
precondition(dm.threads == nil)
dm.installCollection(seed)
precondition(dm.filtered(0).count == 3 && dm.messageCount == 1 && dm.stories == [savedStory])
var conversation = dm.filtered(1)[1]
conversation.unread = false
dm.put(conversation)
precondition(dm.messageCount == 0)
conversation.folder = 3
conversation.unread = true
dm.put(conversation)
precondition(dm.filtered(3).count == 1 && dm.filtered(0).count == 2 && dm.messageCount == 1)
var line = DMLine(text:"Tudo bem?",mine:false)
conversation.save(line)
line.text = "Olá"
conversation.save(line)
precondition(conversation.lines.count == 1 && conversation.preview == "Olá")
precondition(DMLine(text:"Oi",mine:false).joins(line))
precondition(!DMLine(text:"Oi",stamp:"18:10",mine:false).joins(line))
precondition(DMLine(text:"🤝").isEmoji && !DMLine(text:"3").isEmoji)
let clip = DMLine(audio:"sim-voice.m4a")
conversation.save(clip)
conversation.save(DMLine(photo:"sim-picture.jpg"))
dm.put(conversation,first:true)
precondition(dm.inbox.first == conversation && dm.keys.contains("sim-voice.m4a") && dm.keys.contains("sim-picture.jpg"))
conversation.remove(clip)
dm.put(conversation)
precondition(!dm.keys.contains("sim-voice.m4a"))
let dmData = try JSONEncoder().encode(dm)
var dmAgain = try JSONDecoder().decode(Page.self,from:dmData)
dmAgain.installCollection(seed)
precondition(dmAgain == dm)
for item in dmAgain.inbox { dmAgain.deleteThread(item.id) }
dmAgain.installCollection(seed)
precondition(dmAgain.inbox.isEmpty && dmAgain.messageCount == 0)
print("Inbox upgrade, read status, filtering, attachments, editing and deletion tests passed")

var streamSeed = seed
var firstPost = FeedPost(author:"demo",image:"sim-original.jpg",second:"sim-slide.jpg",likes:116000,comments:2125)
let sampleFeed = HomeFeed(posts:[firstPost],people:[FeedPerson(name:"exemplo",avatar:"sim-face.jpg")])
streamSeed.homeFeed = sampleFeed
var feedTestPage = dm
let previousGrid = feedTestPage.items
let previousStoryList = feedTestPage.stories
let previousInbox = feedTestPage.inbox
feedTestPage.installCollection(streamSeed)
precondition(feedTestPage.homeFeed == sampleFeed && feedTestPage.inbox == previousInbox)
precondition(feedTestPage.items == previousGrid && feedTestPage.stories == previousStoryList)
precondition(feedTestPage.keys.contains("sim-face.jpg") && feedTestPage.keys.contains("sim-slide.jpg"))
firstPost.toggleLike()
firstPost.toggleRepost()
precondition(firstPost.likes == 116001 && firstPost.reposts == 1 && firstPost.liked)
firstPost.toggleLike()
firstPost.toggleRepost()
precondition(firstPost.likes == 116000 && firstPost.reposts == 0)
firstPost.reply("   ",as:"user")
firstPost.reply("Oi",as:"user")
precondition(firstPost.comments == 2126 && firstPost.replies.count == 1)
firstPost.removeReply(firstPost.replies[0].id)
precondition(firstPost.comments == 2125 && firstPost.replies.isEmpty)
let recipientID = feedTestPage.inbox.last!.id
feedTestPage.sharePost(firstPost.id,photo:"sim-slide.jpg",to:recipientID)
precondition(feedTestPage.inbox.first?.lines.last?.photo == "sim-slide.jpg" && feedTestPage.scrollingFeed.posts[0].shares == 1)
feedTestPage.scrollingFeed.posts[0].saved = true
let feedData = try JSONEncoder().encode(feedTestPage)
var feedReload = try JSONDecoder().decode(Page.self,from:feedData)
feedReload.installCollection(streamSeed)
precondition(feedReload == feedTestPage)
feedReload.scrollingFeed.posts.removeAll()
feedReload.installCollection(streamSeed)
precondition(feedReload.scrollingFeed.posts.isEmpty && feedReload.keys.contains("sim-slide.jpg"))
precondition(!feedReload.keys.contains("sim-original.jpg"))
print("Home feed migration, separate grid, reactions, sharing, attachments and persistence tests passed")

var railSeed = streamSeed
let originalPeople = [FeedPerson(name:"perfil.a",avatar:"local-avatar-a.png"),
                      FeedPerson(name:"perfil.b",avatar:"local-avatar-b.png"),
                      FeedPerson(name:"perfil.c",avatar:"local-avatar-c.png",hidden:true)]
railSeed.homeFeed?.people = originalPeople + [FeedPerson(name:" PERFIL.B ")]
railSeed.homeFeed?.peopleRevision = 1
var railPage = feedTestPage
let beforeRail = railPage
railPage.installCollection(railSeed)
precondition(railPage.scrollingFeed.people == originalPeople)
precondition(railPage.storyRail.map(\.name) == ["perfil.a","perfil.b"])
precondition(railPage.scrollingFeed.posts == beforeRail.scrollingFeed.posts)
precondition(railPage.scrollingFeed.suggestions == beforeRail.scrollingFeed.suggestions)
precondition(railPage.inbox == beforeRail.inbox && railPage.stories == beforeRail.stories)
var editedGuest = originalPeople[0]
editedGuest.avatar = "sim-guest.jpg"
editedGuest.storyPhoto = "sim-guest-story.jpg"
editedGuest.name = "alterado"
railPage.scrollingFeed.updatePerson(editedGuest)
railPage.scrollingFeed.people.swapAt(0,1)
let railBytes = try JSONEncoder().encode(railPage)
var restoredRail = try JSONDecoder().decode(Page.self,from:railBytes)
restoredRail.installCollection(railSeed)
precondition(restoredRail == railPage && restoredRail.storyRail.last == editedGuest)
precondition(restoredRail.keys.contains("sim-guest.jpg") && restoredRail.keys.contains("sim-guest-story.jpg"))
restoredRail.scrollingFeed.people.removeAll()
restoredRail.installCollection(railSeed)
precondition(restoredRail.storyRail.isEmpty)
print("Story strip upgrade, visibility, ordering, deduplication and saved media tests passed")

func testAutomaticStories() throws {
    for input in ["20000","20.000","20 mil"," 20 MIL "] {
        precondition(StoryEstimate.parse(input) == 20000)
    }
    precondition(StoryEstimate.parse("19,8 mil") == 19800)
    for invalid in ["", "xyz", "-1", "1.2", "10.000.000.000", "1,02", "mil"] {
        precondition(StoryEstimate.parse(invalid) == nil)
    }
    let example = StoryEstimate(views:2787)
    precondition(example.reach == 2625 && example.interactions == 11 && example.activity == 2)
    precondition(example.likes == 2 && example.shared == 9)
    precondition(example.next == 1225 && example.forward == 941)
    precondition(example.exits == 252 && example.back == 21)
    let values = StoryEstimate.series(first:20000,count:4)
    precondition(values.map(\.views) == [20000,19800,19200,18100])
    precondition(values.map(\.interactions) == [79,78,76,71])
    precondition(values.map(\.reach) == [18837,18649,18084,17048])
    precondition(StoryEstimate.series(first:20000,count:100).prefix(4).elementsEqual(values))
    for base in [0,1,2,50,78,1020,80000,9_999_999_999,Int.max] {
        let series = StoryEstimate.series(first:base,count:500)
        for (a,b) in zip(series,series.dropFirst()) {
            precondition(a.views >= b.views && a.reach >= b.reach && b.views >= b.reach)
            precondition(a.interactions >= b.interactions && b.interactions == b.likes + b.shared)
            precondition([b.views,b.activity,b.next,b.forward,b.exits,b.back].allSatisfy { $0 >= 0 })
            precondition(b.next + b.forward + b.exits + b.back <= b.views)
        }
    }
    var page = Page()
    page.stories = [Story(image:"sample:1",views:123)]
    var saved = Story(image:"archived.jpg",views:841,interactions:18)
    saved.archived = true
    page.activitySet = [Story(image:"test.jpg",caption:"Teste"),saved]
    page.storyPage.projectStories(from:20000)
    for _ in 0..<3 { page.storyPage.appendStory(Story()) }
    precondition(page.storyPage.activeStories.map(\.views) == values.map(\.views))
    precondition(page.storyPage.stories[0].image == "test.jpg" && page.storyPage.stories[0].caption == "Teste")
    precondition(page.stories[0].views == 123 && page.storyProjection == nil && page.activityProjection == 20000)
    precondition(page.storyPage.stories[1] == saved)
    for item in page.storyPage.activeStories {
        precondition(item.reach == item.metrics.unique && item.share == 99.9)
        precondition(item.likes + item.shared + item.replies == item.interactions)
        precondition(item.activity == (item.metrics.visits ?? 0) + item.metrics.gained)
    }
    page.storyPage.setStoryViews(2787,at:2)
    precondition(page.storyPage.stories[2].metrics.navigation == 2439)
    precondition(page.storyPage.stories[2].interactions == 11 && page.storyPage.stories[0].views == 20000)
    page.storyPage.setStoryViews(10000,at:0)
    precondition(page.storyPage.activeStories.map(\.views) == [10000,9900,9600,9050])
    page.storyPage.setArchived(true,at:2)
    precondition(page.storyPage.activeStories.map(\.views) == [10000,9900,9600])
    page.storyPage.deleteStory(at:0)
    precondition(page.storyPage.activeStories.map(\.views) == [10000,9900])
    page.storyPage.setArchived(false,at:1)
    precondition(page.storyPage.activeStories.map(\.views) == [10000,9900,9600])
    page.usesActivitySet = false
    page.storyPage.projectStories(from:100)
    precondition(page.stories[0].views == 100 && page.activityProjection == 10000)
    let data = try JSONEncoder().encode(page)
    var reloaded = try JSONDecoder().decode(Page.self,from:data)
    precondition(reloaded == page)
    reloaded.usesActivitySet = true
    precondition(reloaded.storyPage.storyProjection == 10000)
    reloaded.storyPage.storyProjection = nil
    reloaded.storyPage.setStoryViews(427,at:1)
    precondition(reloaded.storyPage.activeStories.map(\.views) == [427,9900,9600])
    print("Automatic Story series, estimates, navigation totals, edits and independent collections tests passed")
}
try testAutomaticStories()

func testProjectionPreview() {
    var source = Page()
    precondition(source.initialProjectionText.isEmpty && source.projectionPreview(from:0).isEmpty)
    var archived = Story(views:9000)
    archived.archived = true
    source.stories = [archived,Story(image:"one.jpg",views:2787),Story(),Story(),Story()]
    let original = source
    precondition(source.initialProjectionText == "2787")
    let rows = source.projectionPreview(from:20000)
    precondition(source == original)
    precondition(rows.map(\.id) == source.activeStories.map(\.id))
    precondition(rows.map(\.position) == [1,2,3,4])
    precondition(rows.map { $0.estimate.views } == [20000,19800,19200,18100])
    source.projectStories(from:20000)
    precondition(source.activeStories.map(\.views) == rows.map { $0.estimate.views })
    precondition(source.initialProjectionText == "20000" && source.stories[0] == archived)
    source.deleteStory(at:1)
    precondition(rows.first?.image == "one.jpg" && source.projectionPreview(from:1).count == 3)
    source.activitySet = [Story(views:0)]
    precondition(source.storyPage.initialProjectionText == "")
    source.storyPage.projectStories(from:0)
    precondition(source.storyPage.projectionPreview(from:0).first?.estimate.views == 0)
    precondition(source.storyProjection == 20000)
    print("Story draft, cancellation, preview snapshots and re-open tests passed")
}
testProjectionPreview()
