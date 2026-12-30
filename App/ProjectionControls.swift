import SwiftUI

struct ProjectionControls:View {
    @Binding var page:Page
    @State private var open = false
    var body:some View {
        Section {
            Button { open = true } label: {
                Label(page.storyProjection == nil ? "Gerar pelo primeiro Story" : "Recalcular pelo primeiro Story",
                      systemImage:"chart.line.downtrend.xyaxis")
            }
            if let base = page.storyProjection {
                LabeledContent("Visualizações iniciais",value:number(base))
                Button("Desativar cálculo automático") { page.storyProjection = nil }
            }
        } header: { Text("Métricas automáticas") } footer: {
            if page.storyProjection == nil {
                Text("Informe apenas o primeiro valor e confira a previsão antes de aplicar.")
            } else {
                Text("Novos Stories seguem a sequência. Alterar o primeiro valor, a ordem ou os Stories ativos recalcula as métricas. Desativar mantém os valores atuais.")
            }
        }
        .sheet(isPresented:$open) { ProjectionDraft(page:$page) }
    }
}

private struct ProjectionDraft:View {
    @Binding var page:Page
    @State private var draft:String
    @FocusState private var focused:Bool
    @Environment(\.dismiss) private var dismiss

    init(page:Binding<Page>) {
        _page = page
        let source = page.wrappedValue
        let first = source.storyProjection ?? source.activeStories.first?.views ?? 0
        _draft = State(initialValue:first > 0 ? number(first) : "")
    }
    var body:some View {
        let active = page.activeStories
        let input = StoryEstimate.parse(draft)
        return NavigationStack {
            Form {
                Section {
                    TextField("Ex. 20.000",text:$draft).keyboardType(.numberPad)
                        .font(.system(size:30,weight:.semibold)).monospacedDigit()
                        .focused($focused).accessibilityLabel("Visualizações do primeiro Story")
                    if let input {
                        Text(number(input)+" visualizações").foregroundStyle(.secondary)
                    } else if !draft.isEmpty {
                        Text("Digite um valor de 0 a 9.999.999.999.").foregroundStyle(.red)
                    }
                } header: { Text("Visualizações do primeiro Story") } footer: {
                    Text("A simulação considera repetições. Por isso, a quantidade de pessoas pode ser menor que o total de visualizações.")
                }
                if let input {
                    let rows = StoryEstimate.series(first:input,count:active.count)
                    Section {
                        ForEach(rows.indices,id:\.self) { index in
                            let row = rows[index]
                            HStack(spacing:12) {
                                Photo(key:active[index].image).frame(width:42,height:66).clipped().cornerRadius(6)
                                VStack(alignment:.leading,spacing:4) {
                                    Text("Story \(index+1)").font(.caption).foregroundStyle(.secondary)
                                    Text(number(row.views)+" visualizações").font(.headline)
                                    Text(number(row.reach)+" pessoas · "+number(row.interactions)+" interações")
                                        .font(.subheadline).foregroundStyle(.secondary)
                                    Text("Atividade do perfil · "+number(row.activity)).font(.caption).foregroundStyle(.secondary)
                                }
                            }.padding(.vertical,2)
                        }
                    } header: { Text("Prévia dos Stories ativos") } footer: {
                        Text("Aplicar substitui as métricas de visualização, interações, navegação e atividade dos Stories ativos, incluindo os percentuais de seguidores. Mantém mídias, nomes, comentários e Stories arquivados.")
                    }
                }
            }.scrollDismissesKeyboard(.interactively)
                .navigationTitle("Sequência automática").navigationBarTitleDisplayMode(.inline)
                .toolbar {
                    ToolbarItem(placement:.cancellationAction) { Button("Cancelar") { dismiss() } }
                    ToolbarItem(placement:.confirmationAction) {
                        Button("Aplicar") {
                            if let input { page.projectStories(from:input); dismiss() }
                        }.disabled(input == nil || active.isEmpty)
                    }
                    ToolbarItemGroup(placement:.keyboard) {
                        Button("Limpar") { draft = "" }
                        Spacer()
                        Button("Ver prévia") { focused = false }
                    }
                }
                .onAppear { focused = true }
        }.tint(.blue)
    }
}
