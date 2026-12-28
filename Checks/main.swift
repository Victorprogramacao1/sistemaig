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
