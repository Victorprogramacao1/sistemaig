import SwiftUI

extension Profile {
    var profileInk:Color { Color(red:10/255,green:14/255,blue:18/255) }
    var profileGray:Color { Color(red:103/255,green:110/255,blue:115/255) }
    var panelColor:Color { Color(red:239/255,green:241/255,blue:245/255) }
    var chipColor:Color { Color(red:238/255,green:242/255,blue:245/255) }
    var accentRed:Color { Color(red:1,green:0,blue:0.19) }
    func top(_ s:CGFloat) -> some View {
        ZStack {
            HStack(spacing:0) {
                Button { create = true } label: {
                    ProfileGlyph(0,s,"plus").frame(width:74*s,height:82*s).contentShape(Rectangle())
                }.accessibilityLabel("Criar")
                Spacer()
                Button { screen = .live } label: {
                    Group {
                        if let art = ProfileArtwork.piece(14) {
                            Image(uiImage:art).renderingMode(.original).resizable().frame(width:46*s,height:34*s)
                        } else {
                            Image(systemName:"waveform").font(.system(size:32*s)).foregroundStyle(.blue)
                        }
                    }.frame(width:74*s,height:82*s).contentShape(Rectangle())
                }.padding(.trailing,15*s).accessibilityLabel("Live")
                Button { menu = true } label: {
                    ProfileGlyph(1,s,"line.3.horizontal").frame(width:74*s,height:82*s).contentShape(Rectangle())
                }.accessibilityLabel("Menu")
            }.padding(.horizontal,26*s)
            Button { edit(.profile) } label: {
                HStack(spacing:0) {
                    Text(p.username.isEmpty ? "Usuário" : p.username).font(.system(size:26.4*s,weight:.bold))
                        .lineLimit(1).minimumScaleFactor(0.52).padding(.trailing,9*s)
                    ProfileGlyph(2,s,"chevron.down")
                    if p.dots { Circle().fill(accentRed).frame(width:13*s,height:13*s).padding(.leading,6*s) }
                }.frame(maxWidth:318*s,minHeight:78*s).contentShape(Rectangle())
            }
        }.frame(height:82*s).foregroundStyle(profileInk)
    }
    func identity(_ s:CGFloat) -> some View {
        HStack(spacing:0) {
            ZStack(alignment:.top) {
                Button { screen = .story } label: {
                    Photo(key:p.avatar,person:true).frame(width:142*s,height:142*s).clipShape(Circle())
                        .padding(8*s).overlay(Circle().stroke(p.ring ? Color.pink : Color(white:0.895),lineWidth:5*s))
                }.padding(.top,43*s).accessibilityLabel("Story")
                if p.showNote && !p.note.isEmpty {
                    Button { edit(.profile) } label: {
                        Text(p.note).font(.system(size:18*s)).foregroundStyle(profileGray)
                            .multilineTextAlignment(.center).lineLimit(2).minimumScaleFactor(0.66)
                            .frame(width:116*s,height:47*s).padding(10*s)
                            .background {
                                ZStack {
                                    RoundedRectangle(cornerRadius:25*s).fill(.white)
                                    Circle().fill(.white).frame(width:24*s,height:24*s).offset(x:-37*s,y:32*s)
                                    Circle().fill(.white).frame(width:9*s,height:9*s).offset(x:-33*s,y:52*s)
                                }.compositingGroup().shadow(color:.black.opacity(0.09),radius:7*s,y:2*s)
                            }
                    }.padding(.top,15*s)
                }
            }.frame(width:194*s,height:208*s,alignment:.top)
            VStack(alignment:.leading,spacing:0) {
                Button { edit(.profile) } label: {
                    HStack(spacing:6*s) {
                        Text(p.name).font(.system(size:23*s,weight:.semibold))
                        if p.badge ?? p.hasCollection ?? false {
                            ProfileGlyph(3,s,"checkmark.circle").foregroundStyle(profileGray)
                        }
                    }.lineLimit(2).minimumScaleFactor(0.65).multilineTextAlignment(.leading)
                        .frame(height:40*s).contentShape(Rectangle())
                }
                HStack(spacing:0) {
                    stat(s,140,p.posts,p.postsLabel)
                    stat(s,189,p.followers,p.followersLabel)
                    stat(s,165,p.following,p.followingLabel)
                }.padding(.top,9*s)
            }.padding(.top,46*s).padding(.leading,10*s)
                .frame(width:515*s,height:208*s,alignment:.topLeading)
        }.foregroundStyle(profileInk)
    }
    func stat(_ s:CGFloat,_ w:CGFloat,_ n:Int,_ label:String) -> some View {
        Button { edit(.metrics) } label: {
            VStack(alignment:.leading,spacing:0) {
                Text(p.formatted(n)).font(.system(size:26*s,weight:.semibold)).frame(height:32*s)
                Text(label).font(.system(size:23*s)).frame(height:28*s)
            }.lineLimit(1).minimumScaleFactor(0.45)
                .frame(width:(w-6)*s,alignment:.leading).padding(.trailing,6*s).contentShape(Rectangle())
        }
    }
    var formattedBio:AttributedString {
        var result = AttributedString(p.bio)
        for token in p.bio.split(whereSeparator:{ $0.isWhitespace }) where token.first == "#" || token.first == "@" {
            if let range = result.range(of:String(token)) {
                result[range].foregroundColor = Color(red:0.2,green:0.27,blue:0.8)
            }
        }
        return result
    }
    func details(_ s:CGFloat) -> some View {
        VStack(alignment:.leading,spacing:0) {
            Button { edit(.profile) } label: {
                VStack(alignment:.leading,spacing:2*s) {
                    if !p.category.isEmpty { Text(p.category).foregroundStyle(profileGray) }
                    if !p.bio.isEmpty { Text(formattedBio).lineSpacing(2*s) }
                    if !p.link.isEmpty { Text(p.link).foregroundStyle(.blue) }
                }.font(.system(size:23*s)).fixedSize(horizontal:false,vertical:true)
                    .multilineTextAlignment(.leading)
                    .frame(maxWidth:.infinity,minHeight:p.bio.isEmpty ? 12*s : 74*s,alignment:.leading)
                    .contentShape(Rectangle())
            }
            if p.showThread || !p.add.isEmpty {
                HStack(spacing:14*s) {
                    if p.showThread {
                        Button { edit(.profile) } label: { pill(p.alias,s,linked:true) }
                    }
                    if !p.add.isEmpty {
                        Button { create = true } label: { pill(p.add,s,linked:false).foregroundStyle(profileGray) }
                    }
                }.padding(.vertical,11*s)
            }
            if p.showPanel {
                Button { edit(.metrics) } label: {
                    VStack(alignment:.leading,spacing:1*s) {
                        Text(p.panel).font(.system(size:23*s,weight:.semibold))
                        Text([p.formatted(p.views),p.metric,p.period].filter { !$0.isEmpty }.joined(separator:" "))
                            .font(.system(size:20*s)).foregroundStyle(profileGray)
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
        }.padding(.horizontal,27*s).frame(width:709*s).foregroundStyle(profileInk)
    }
    func pill(_ text:String,_ s:CGFloat,linked:Bool) -> some View {
        HStack(spacing:6*s) {
            if linked { ProfileGlyph(4,s,"at") }
            else { Image(systemName:"plus").font(.system(size:18*s)) }
            Text(text).font(.system(size:20*s,weight:.semibold)).lineLimit(1).minimumScaleFactor(0.55)
        }.padding(.horizontal,13*s).frame(height:39*s)
            .overlay(Capsule().strokeBorder(.gray.opacity(0.25),lineWidth:1.25*s))
    }
    func chip(_ title:String,_ s:CGFloat) -> some View {
        Text(title).font(.system(size:(title.count > 12 ? 17 : 23)*s,weight:.semibold))
            .lineLimit(2).minimumScaleFactor(0.56).padding(.horizontal,4*s)
            .frame(maxWidth:.infinity,minHeight:52*s).background(chipColor,in:RoundedRectangle(cornerRadius:12*s))
    }
}
