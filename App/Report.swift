import SwiftUI

struct Report:View {
    let story:Story
    let info:()->Void
    let edit:()->Void
    let pink = Color(red:0.77,green:0.14,blue:0.72)
    let purple = Color(red:0.31,green:0.05,blue:0.85)
    var body:some View {
        VStack(alignment:.leading,spacing:0) {
            heading("Visão geral").padding(.top,8).padding(.bottom,12)
            line("Visualizações",story.views)
            line("Interações",story.interactions)
            line("Atividade do perfil",story.activity)
            divider
            heading("Visualizações")
            Button(action:edit) {
                ZStack {
                    Circle().stroke(Color.gray.opacity(0.12),lineWidth:12)
                    arc(0,story.share/100,pink)
                    arc(story.share/100,1,purple)
                    VStack(spacing:4) {
                        Text("Visualizações").font(.caption)
                        Text(number(story.views)).font(.system(size:40,weight:.bold))
                            .lineLimit(1).minimumScaleFactor(0.4).padding(.horizontal,28)
                    }
                }.aspectRatio(1,contentMode:.fit).frame(maxWidth:240).frame(maxWidth:.infinity)
                    .padding(.vertical,48)
            }
            legend("Seguidores",story.share,pink)
            legend("Não seguidores",100-story.share,purple)
            divider
            heading("Interações")
            line("Curtidas",story.likes)
            line("Respostas",story.replies)
            line("Compartilhamentos",story.shared)
            Button("Editar dados do Story",action:edit).foregroundStyle(.indigo).padding(.vertical,20)
        }.padding(.horizontal,17).padding(.bottom,20)
    }
    @ViewBuilder func arc(_ start:Double,_ end:Double,_ color:Color) -> some View {
        if end > start {
            let gap = end-start < 1 ? min(0.0015,(end-start)/4) : 0
            Circle().trim(from:CGFloat(start+gap),to:CGFloat(end-gap)).stroke(color,lineWidth:12).rotationEffect(.degrees(-90))
        }
    }
    func heading(_ name:String) -> some View {
        Button(action:info) {
            HStack { Text(name).font(.system(size:20,weight:.bold)); Image(systemName:"info.circle").font(.subheadline.bold()) }
        }
    }
    var divider:some View {
        Color(white:0.94).frame(height:6).padding(.horizontal,-17).padding(.vertical,25)
    }
    func line(_ name:String,_ count:Int) -> some View {
        Button(action:edit) {
            HStack { Text(name); Spacer(); Text(number(count)) }.font(.system(size:15)).frame(height:39).contentShape(Rectangle())
        }
    }
    func legend(_ title:String,_ value:Double,_ color:Color) -> some View {
        Button(action:edit) {
            HStack(spacing:5) {
                Circle().fill(color).frame(width:6,height:6)
                Text(title)
                Spacer()
                Text(percent(value))
            }.font(.system(size:15)).frame(height:34).contentShape(Rectangle())
        }
    }
}
