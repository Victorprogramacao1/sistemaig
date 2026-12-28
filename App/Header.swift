import SwiftUI

extension Profile {
    func top(_ s: CGFloat) -> some View {
        HStack(spacing:0) {
            Button { create = true } label: {
                Region(0,98,127,88,"Criar Story ou live") { Image(systemName:"plus") }
            }
            Button { screen = .settings } label: {
                Region(127,98,391,88,handle,original:handle == preset.handle) {
                    HStack(spacing:7*s) {
                        Text(handle).font(.system(size:27*s,weight:.bold)).lineLimit(1).minimumScaleFactor(0.5)
                        Image(systemName:"chevron.down").font(.system(size:17*s))
                        Circle().fill(.red).frame(width:12*s,height:12*s)
                    }.padding(.leading,35*s)
                }
            }
            Button { screen = .live } label: {
                Region(518,98,81,88,"Live simulada") { Image(systemName:"waveform").foregroundStyle(.blue) }
            }
            Button { menu = true } label: {
                Region(599,98,110,88,"Menu") { Image(systemName:"line.3.horizontal") }
            }
        }.font(.system(size:34*s,weight:.medium))
    }

    func identity(_ s:CGFloat) -> some View {
        HStack(spacing:0) {
            Button { screen = .story } label: {
                Region(0,186,190,200,"Story • "+note,
                       original:pictures.images[0] === Template.artwork[0] && note == preset.note) {
                    ZStack(alignment:.top) {
                        pictures.image(0).resizable().scaledToFill()
                            .frame(width:142*s,height:142*s).clipShape(Circle())
                            .padding(8*s).overlay(Circle().stroke(.gray.opacity(0.23),lineWidth:5*s))
                            .padding(.top,35*s)
                        Text(note).font(.system(size:19*s)).foregroundStyle(.secondary)
                            .multilineTextAlignment(.center).lineLimit(2).minimumScaleFactor(0.7)
                            .frame(width:115*s).padding(9*s)
                            .background(.white,in:RoundedRectangle(cornerRadius:26*s))
                            .shadow(color:.black.opacity(0.13),radius:7*s)
                            .padding(.top,9*s)
                    }
                }.overlay {
                    if photo != nil {
                        Circle().stroke(.pink,lineWidth:4*s).frame(width:160*s,height:160*s)
                            .offset(x:2*s,y:15*s)
                    }
                }
            }
            VStack(spacing:0) {
                Region(190,186,519,81,name,original:name == preset.name) {
                    Text(name).font(.system(size:24*s,weight:.semibold)).lineLimit(1)
                        .minimumScaleFactor(0.6).padding(.leading,14*s).padding(.bottom,8*s)
                        .frame(maxWidth:.infinity,maxHeight:.infinity,alignment:.bottomLeading)
                }
                HStack(spacing:0) {
                    stat(s,190,145,posts,preset.posts,"posts",14)
                    stat(s,335,188,followers,preset.followers,"seguidores",9)
                    stat(s,523,186,following,preset.following,"seguindo",10)
                }
            }
        }
    }

    func stat(_ s:CGFloat,_ x:Int,_ w:Int,_ n:Int,_ base:Int,_ title:String,_ inset:CGFloat) -> some View {
        Button { screen = .settings } label: {
            Region(x,267,w,119,number(n)+" "+title,original:n == base) {
                VStack(alignment:.leading,spacing:0) {
                    Text(short(n)).font(.system(size:27*s,weight:.semibold))
                    Text(title).font(.system(size:23*s))
                }.lineLimit(1).minimumScaleFactor(0.55)
                    .padding(.leading,inset*s).padding(.top,7*s)
                    .frame(maxWidth:.infinity,maxHeight:.infinity,alignment:.topLeading)
            }
        }
    }

    func details(_ s: CGFloat) -> some View {
        VStack(spacing:0) {
            if bio == preset.bio && Template.sheet != nil {
                Region(0,386,709,76,bio) { Text(bio) }
            } else {
                Text(bio).font(.system(size:23*s)).fixedSize(horizontal:false,vertical:true)
                    .padding(.horizontal,27*s).padding(.vertical,7*s)
                    .frame(width:709*s,alignment:.leading)
            }
            HStack(spacing:0) {
                Button { screen = .settings } label: {
                    Region(0,462,277,58,"@"+handle,original:handle == preset.handle) {
                        Text("@"+handle).font(.system(size:21*s,weight:.semibold)).lineLimit(1)
                            .minimumScaleFactor(0.55).padding(.horizontal,12*s).frame(height:39*s)
                            .overlay(Capsule().stroke(.gray.opacity(0.25))).padding(.leading,21*s)
                    }
                }
                Button { create = true } label: {
                    Region(277,462,432,58,"Adicionar") {
                        Text("＋ Adicionar").padding(.horizontal,15*s).frame(height:39*s)
                            .overlay(Capsule().stroke(.gray.opacity(0.25)))
                            .frame(maxWidth:.infinity,alignment:.leading).padding(.leading,8*s)
                    }
                }
            }.font(.system(size:21*s))
            Button { screen = .settings } label: {
                Region(0,520,709,111,"Seu painel, "+number(views)+" visualizações nos últimos 30 dias",original:views == preset.views) {
                    VStack(alignment:.leading,spacing:2*s) {
                        Text("Seu painel").font(.system(size:24*s,weight:.semibold))
                        Text(short(views)+" visualizações nos últimos 30 dias.")
                            .font(.system(size:21*s)).foregroundStyle(.secondary)
                    }.padding(.leading,23*s).frame(width:655*s,height:92*s,alignment:.leading)
                        .background(panelColor,in:RoundedRectangle(cornerRadius:16*s))
                }
            }
            HStack(spacing:0) {
                Button { screen = .settings } label: {
                    Region(0,631,244,74,"Editar") { chip("Editar",s).padding(.leading,22*s) }
                }
                ShareLink(item:"Perfil simulado • @"+handle+"\n"+bio) {
                    Region(244,631,221,74,"Compartilhar perfil") { chip("Compartilhar perfil",s) }
                }
                Button { tab = 1 } label: {
                    Region(465,631,244,74,"Assinatura") { chip("Assinatura",s).padding(.trailing,22*s) }
                }
            }
        }
    }
    var panelColor:Color { Color(red:0.934,green:0.945,blue:0.954) }
    func chip(_ title:String,_ s:CGFloat) -> some View {
        Text(title).font(.system(size:(title.count > 12 ? 18 : 23)*s,weight:.semibold))
            .frame(width:212*s,height:52*s).background(panelColor,in:RoundedRectangle(cornerRadius:12*s))
    }
}
