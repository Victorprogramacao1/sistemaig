import SwiftUI

struct Report:View {
    let story:Story
    let info:()->Void
    let edit:()->Void
    let s:CGFloat
    @State private var segment = 0
    let pink = Color(red:193/255,green:40/255,blue:191/255)
    let purple = Color(red:0.30,green:0.03,blue:0.85)
    var stats:StoryStats { story.metrics }
    var body:some View {
        VStack(alignment:.leading,spacing:0) {
            heading("Visão geral").padding(.top,13*s).padding(.bottom,12*s)
            line("Visualizações",story.views)
            line("Interações",story.interactions)
            line("Atividade do perfil",story.activity)
            divider
            ring("Visualizações",story.views,story.share)
            rule
            line("Visualizadores",stats.unique ?? story.reach)
            divider
            ring("Interações",story.interactions,stats.interactionShare)
            detail
            divider
            heading("Atividade do perfil",story.activity).padding(.bottom,12*s)
            line("Visitas ao perfil",stats.visits ?? max(0,story.activity-stats.gained))
            line("Seguidores",stats.gained)
            divider
            groups
        }.padding(.horizontal,16*s).padding(.bottom,32*s)
    }
    @ViewBuilder var detail:some View {
        rule
        line("Curtidas",story.likes)
        line("Respostas",story.replies)
        line("Compartilhamentos",story.shared)
        if !stats.sticker.isEmpty || stats.taps > 0 {
            rule
            line("Toques em figurinhas",stats.taps,true)
            line(stats.sticker.isEmpty ? "Figurinha" : stats.sticker,stats.taps)
        }
        rule
        line("Navegação",stats.navigation,true)
        line("Próximo story",stats.next)
        line("Avanço",stats.forward)
        line("Saiu",stats.exits)
        line("Voltar",stats.back)
    }
    var groups:some View {
        let values = stats.groups(segment)
        return VStack(alignment:.leading,spacing:0) {
            heading("Público")
            HStack(spacing:8*s) {
                ForEach(0..<3,id:\.self) { i in
                    Button { segment = i } label: {
                        Text(["Gênero","País","Idade"][i]).font(.system(size:12*s,weight:.semibold))
                            .padding(.horizontal,16*s).frame(height:38*s)
                            .background(segment == i ? Color(white:0.945) : .white,in:Capsule())
                            .overlay(Capsule().stroke(.black.opacity(segment == i ? 0 : 0.16)))
                    }
                }
            }.padding(.top,18*s).padding(.bottom,40*s)
            ForEach(values.indices,id:\.self) { i in
                let pair = values[i]
                Button(action:edit) {
                    VStack(alignment:.leading,spacing:2*s) {
                        Text(pair.0).font(.system(size:14*s))
                        HStack(spacing:12*s) {
                            GeometryReader { box in
                                ZStack(alignment:.leading) {
                                    Capsule().fill(Color(white:0.93))
                                    Capsule().fill(i%2 == 0 ? pink : purple)
                                        .frame(width:box.size.width*CGFloat(pair.1/100))
                                }
                            }.frame(height:8*s)
                            Text(percent(pair.1)).font(.system(size:14*s,weight:.semibold))
                                .frame(width:50*s,alignment:.trailing)
                        }
                    }.padding(.bottom,8*s)
                }
            }
            if values.isEmpty { Button("Editar distribuição",action:edit).foregroundStyle(.indigo) }
        }
    }
    @ViewBuilder func ring(_ label:String,_ count:Int,_ value:Double) -> some View {
        heading(label)
        Button(action:edit) {
            ZStack {
                Circle().stroke(Color(white:0.94),lineWidth:12*s)
                if value > 99 && value <= 100 {
                    Circle().stroke(pink,lineWidth:12*s)
                } else {
                    arc(0,value/100,pink)
                    arc(value/100,1,purple)
                }
                Text(label).font(.system(size:12*s)).offset(y:-35*s)
                Text(Story.insightNumber(count)).font(.system(size:40*s,weight:.medium))
                    .foregroundStyle(.black).lineLimit(1).minimumScaleFactor(0.4).padding(.horizontal,28*s)
            }.frame(width:240*s,height:240*s).frame(maxWidth:.infinity)
                .padding(.top,45*s).padding(.bottom,48*s)
        }
        legend("Seguidores",value,pink)
        legend("Não seguidores",100-value,purple)
    }
    @ViewBuilder func arc(_ start:Double,_ end:Double,_ color:Color) -> some View {
        if end > start {
            let gap = end-start < 1 ? min(0.0016,(end-start)/4) : 0
            Circle().trim(from:CGFloat(start+gap),to:CGFloat(end-gap)).stroke(color,lineWidth:12*s).rotationEffect(.degrees(-90))
        }
    }
    func heading(_ name:String,_ count:Int? = nil) -> some View {
        HStack(spacing:8*s) {
            Button(action:info) {
                HStack(spacing:8*s) {
                    Text(name)
                    if ActivityAssets.glyph(7) != nil {
                        ActivityGlyph(index:7,size:16*s)
                    } else {
                        Image(systemName:"info.circle").font(.system(size:15*s,weight:.semibold))
                    }
                }
            }
            Spacer()
            if let count { Button(Story.insightNumber(count),action:edit) }
        }.font(.system(size:20*s,weight:.bold)).frame(height:26*s)
    }
    var divider:some View {
        Color(red:240/255,green:242/255,blue:245/255).frame(height:6*s)
            .padding(.horizontal,-16*s).padding(.top,25*s).padding(.bottom,29*s)
    }
    var rule:some View { Divider().opacity(0.45).padding(.vertical,15*s) }
    func line(_ name:String,_ count:Int,_ strong:Bool = false) -> some View {
        Button(action:edit) {
            HStack { Text(name); Spacer(); Text(Story.insightNumber(count)) }
                .font(.system(size:(strong ? 16 : 14)*s,weight:strong ? .bold : .regular))
                .frame(height:(strong ? 46 : 39)*s).contentShape(Rectangle())
        }
    }
    func legend(_ title:String,_ value:Double,_ color:Color) -> some View {
        Button(action:edit) {
            HStack(spacing:4*s) {
                Circle().fill(color).frame(width:6*s,height:6*s)
                Text(title)
                Spacer()
                Text(percent(value))
            }.font(.system(size:14*s)).frame(height:33*s).contentShape(Rectangle())
        }
    }
}

struct PendingInsights:View {
    let s:CGFloat
    let edit:()->Void
    var body:some View {
        Button(action:edit) {
            VStack(spacing:0) {
                StorySymbol.chart.icon(50.4*s,stroke:0.95)
                    .frame(width:96*s,height:96*s)
                    .overlay(Circle().strokeBorder(lineWidth:2*s))
                Text("Insights").font(.system(size:24*s,weight:.semibold))
                    .frame(height:30*s).padding(.top,16*s)
                Text("Você verá os insights aqui quando\nestiverem disponíveis.")
                    .font(.system(size:14*s)).multilineTextAlignment(.center)
                    .foregroundStyle(Color(red:0.41,green:0.44,blue:0.47))
                    .fixedSize(horizontal:false,vertical:true).padding(.top,15*s)
            }.frame(maxWidth:.infinity).contentShape(Rectangle())
        }.padding(.top,72*s).accessibilityHint("Editar métricas do Story")
    }
}
