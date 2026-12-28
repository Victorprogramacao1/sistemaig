import Foundation
let testName = UUID().uuidString
let defaults = UserDefaults(suiteName:testName)!
defer { defaults.removePersistentDomain(forName:testName) }
let seed = Template(handle:"teste",name:"Teste",bio:"Bio",note:"Nota",posts:100,followers:10000,following:10,views:30000,captions:["Título"],impressions:[7000])
defaults.set(123456,forKey:"pack2.followers")
defaults.set("Perfil atualizado",forKey:"pack2.name")
defaults.set(777,forKey:"storyViews")
var p = Page.initial(seed,prefix:"pack2.",defaults:defaults,directory:FileManager.default.temporaryDirectory)
precondition(p.followers == 123456 && p.name == "Perfil atualizado" && p.storyViews == 777)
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
p.storyText = "Texto"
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
