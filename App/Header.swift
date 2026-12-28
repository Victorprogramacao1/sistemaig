import SwiftUI

extension Profile {
    func top(_ s:CGFloat) -> some View {
        ZStack {
            HStack {
                Button { create = true } label: { Image(systemName:"plus").frame(width:74*s,height:82*s) }
                Spacer()
                Button { screen = .live } label: {
                    Path { path in
                        path.move(to:CGPoint(x:1*s,y:17*s))
                        path.addCurve(to:CGPoint(x:11*s,y:24*s),control1:CGPoint(x:19*s,y:-14*s),control2:CGPoint(x:12*s,y:8*s))
                        path.addCurve(to:CGPoint(x:24*s,y:25*s),control1:CGPoint(x:33*s,y:-10*s),control2:CGPoint(x:25*s,y:6*s))
                        path.addCurve(to:CGPoint(x:38*s,y:17*s),control1:CGPoint(x:38*s,y:-6*s),control2:CGPoint(x:26*s,y:40*s))
                    }.stroke(.blue,style:StrokeStyle(lineWidth:4*s,lineCap:.round,lineJoin:.round)).frame(width:39*s,height:28*s).frame(width:74*s,height:82*s)
                }.accessibilityLabel("Live simulada")
                Button { menu = true } label: {
                    Image(systemName:"line.3.horizontal").frame(width:74*s,height:82*s)
                }.accessibilityLabel("Menu")
            }.padding(.horizontal,26*s).font(.system(size:34*s,weight:.medium))
            Button { edit(.profile) } label: {
                HStack(spacing:8*s) {
                    Text(p.username.isEmpty ? "Usuário" : p.username).font(.system(size:27*s,weight:.bold))
                        .lineLimit(1).minimumScaleFactor(0.52)
                    Image(systemName:"chevron.down").font(.system(size:17*s,weight:.semibold))
                    if p.dots { Circle().fill(.red).frame(width:13*s,height:13*s) }
                }.frame(maxWidth:320*s,minHeight:78*s).contentShape(Rectangle())
            }
        }.frame(height:80*s)
    }
    func identity(_ s:CGFloat) -> some View {
        HStack(spacing:0) {
            ZStack(alignment:.top) {
                Button { screen = .story } label: {
                    Photo(key:p.avatar,person:true).frame(width:142*s,height:142*s).clipShape(Circle())
                        .padding(8*s).overlay(Circle().stroke(p.ring ? Color.pink : .gray.opacity(0.23),lineWidth:5*s))
                }.padding(.top,35*s).accessibilityLabel("Story")
                if p.showNote && !p.note.isEmpty {
                    Button { edit(.profile) } label: {
                        Text(p.note).font(.system(size:19*s)).foregroundStyle(.secondary)
                            .multilineTextAlignment(.center).lineLimit(2).minimumScaleFactor(0.65)
                            .frame(width:115*s).padding(9*s)
                            .background(.white,in:RoundedRectangle(cornerRadius:26*s))
                            .shadow(color:.black.opacity(0.14),radius:7*s)
                    }.padding(.top,9*s)
                }
            }.frame(width:190*s,height:200*s)
            VStack(alignment:.leading,spacing:15*s) {
                Button { edit(.profile) } label: {
                    HStack(spacing:6*s) {
                        Text(p.name).font(.system(size:24*s,weight:.semibold))
                        if p.badge ?? p.hasCollection ?? false { Image(systemName:"checkmark.circle").font(.system(size:21*s)).foregroundStyle(.secondary) }
                    }
                        .lineLimit(2).minimumScaleFactor(0.65).multilineTextAlignment(.leading)
                }
                HStack(spacing:0) {
                    stat(s,140,p.posts,p.postsLabel)
                    stat(s,189,p.followers,p.followersLabel)
                    stat(s,165,p.following,p.followingLabel)
                }
            }.padding(.leading,14*s).padding(.bottom,10*s).frame(width:519*s,alignment:.leading)
        }
    }
    func stat(_ s:CGFloat,_ w:CGFloat,_ n:Int,_ label:String) -> some View {
        Button { edit(.metrics) } label: {
            VStack(alignment:.leading,spacing:0) {
                Text(p.formatted(n)).font(.system(size:27*s,weight:.semibold))
                Text(label).font(.system(size:23*s))
            }.lineLimit(1).minimumScaleFactor(0.45)
                .frame(width:(w-6)*s,alignment:.leading).padding(.trailing,6*s).contentShape(Rectangle())
        }
    }
    var formattedBio:AttributedString {
        var result = AttributedString(p.bio)
        for token in p.bio.split(whereSeparator:{ $0.isWhitespace }) where token.first == "#" || token.first == "@" {
            if let range = result.range(of:String(token)) { result[range].foregroundColor = .blue }
        }
        return result
    }
    func details(_ s:CGFloat) -> some View {
        VStack(alignment:.leading,spacing:0) {
            Button { edit(.profile) } label: {
                VStack(alignment:.leading,spacing:2*s) {
                    if !p.category.isEmpty { Text(p.category).foregroundStyle(.secondary) }
                    if !p.bio.isEmpty { Text(formattedBio) }
                    if !p.link.isEmpty { Text(p.link).foregroundStyle(.blue) }
                }.font(.system(size:23*s)).fixedSize(horizontal:false,vertical:true)
                    .multilineTextAlignment(.leading).padding(.vertical,7*s)
                    .frame(maxWidth:.infinity,alignment:.leading).contentShape(Rectangle())
            }
            HStack(spacing:14*s) {
                if p.showThread {
                    Button { edit(.profile) } label: { pill("@ "+p.alias,s) }
                }
                if !p.add.isEmpty {
                    Button { create = true } label: { pill("＋ "+p.add,s).foregroundStyle(.secondary) }
                }
            }.padding(.vertical,11*s)
            if p.showPanel {
                Button { edit(.metrics) } label: {
                    VStack(alignment:.leading,spacing:2*s) {
                        Text(p.panel).font(.system(size:24*s,weight:.semibold))
                        Text([p.formatted(p.views),p.metric,p.period].filter { !$0.isEmpty }.joined(separator:" "))
                            .font(.system(size:21*s)).foregroundStyle(.secondary)
                    }.multilineTextAlignment(.leading).padding(.horizontal,23*s).padding(.vertical,13*s)
                        .frame(maxWidth:.infinity,minHeight:92*s,alignment:.leading)
                        .background(panelColor,in:RoundedRectangle(cornerRadius:16*s))
                }.padding(.vertical,9*s)
            }
            HStack(spacing:9*s) {
                if !p.edit.isEmpty { Button { edit(.profile) } label: { chip(p.edit,s) } }
                if !p.share.isEmpty {
                    ShareLink(item:"Perfil simulado • @"+p.username+"\n"+(p.shareText.isEmpty ? p.bio : p.shareText)) {
                        chip(p.share,s)
                    }
                }
                if !p.subscription.isEmpty { Button { tab = 1 } label: { chip(p.subscription,s) } }
            }.padding(.top,6*s).padding(.bottom,14*s)
        }.padding(.horizontal,27*s).frame(width:709*s)
    }
    var panelColor:Color { Color(red:0.934,green:0.945,blue:0.954) }
    func pill(_ text:String,_ s:CGFloat) -> some View {
        Text(text).font(.system(size:21*s,weight:.semibold)).lineLimit(1)
            .minimumScaleFactor(0.55).padding(.horizontal,14*s).frame(height:39*s)
            .overlay(Capsule().stroke(.gray.opacity(0.25)))
    }
    func chip(_ title:String,_ s:CGFloat) -> some View {
        Text(title).font(.system(size:(title.count > 12 ? 18 : 23)*s,weight:.semibold))
            .lineLimit(2).minimumScaleFactor(0.56).padding(.horizontal,4*s)
            .frame(maxWidth:.infinity,minHeight:52*s).background(panelColor,in:RoundedRectangle(cornerRadius:12*s))
    }
}
