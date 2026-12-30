import SwiftUI

// This section lives in both the Story list and the individual Story editor.
// Keep the draft local so opening or cancelling never writes to the profile.
struct ProjectionControls:View {
    @Binding var page:Page
    @State private var editing = false
    @State private var draft = ""
    @FocusState private var focused:Bool

    var body:some View {
        Section {
            if editing {
                editor
            } else {
                Button {
                    draft = page.initialProjectionText
                    editing = true
                } label: {
                    Label(page.storyProjection == nil ? "Gerar pelo primeiro Story" : "Recalcular pelo primeiro Story",
                          systemImage:"chart.line.downtrend.xyaxis")
                }.accessibilityIdentifier("projection.open")
                if let base = page.storyProjection {
                    LabeledContent("Visualizações iniciais",value:number(base))
                    Button("Desativar cálculo automático") { page.storyProjection = nil }
                }
            }
        } header: { Text("Métricas automáticas") } footer: {
            if editing {
                Text("A simulação inclui repetições. Aplicar substitui as métricas e os percentuais dos Stories ativos. Mídias, nomes, comentários e Stories arquivados são mantidos.")
            } else if page.storyProjection == nil {
                Text("Informe apenas o primeiro valor e confira a previsão antes de aplicar.")
            } else {
                Text("Novos Stories seguem a sequência. Alterar o primeiro valor, a ordem ou os Stories ativos recalcula as métricas. Desativar mantém os valores atuais.")
            }
        }
    }

    @ViewBuilder private var editor:some View {
        let input = StoryEstimate.parse(draft)
        VStack(alignment:.leading,spacing:8) {
            Text("Visualizações do primeiro Story").font(.subheadline)
            HStack {
                TextField("Ex. 20.000",text:$draft).keyboardType(.numberPad)
                    .font(.system(size:28,weight:.semibold)).monospacedDigit()
                    .focused($focused).accessibilityLabel("Visualizações do primeiro Story")
                    .accessibilityIdentifier("projection.input")
                if !draft.isEmpty {
                    Button { draft = "" } label: {
                        Image(systemName:"xmark.circle.fill").foregroundStyle(.secondary)
                            .frame(width:40,height:44)
                    }.buttonStyle(.borderless).accessibilityLabel("Limpar")
                }
            }.frame(minHeight:44)
            if input == nil && !draft.isEmpty {
                Text("Digite um valor de 0 a 9.999.999.999.").foregroundStyle(.red).font(.footnote)
            }
        }
        HStack {
            Button("Cancelar") {
                focused = false
                editing = false
            }.buttonStyle(.borderless).accessibilityIdentifier("projection.cancel")
            Spacer()
            if focused {
                Button("Ver prévia") { focused = false }.buttonStyle(.borderless)
            }
            Button("Aplicar") {
                guard let value = StoryEstimate.parse(draft),!page.visibleIndices.isEmpty else { return }
                focused = false
                var updated = page
                updated.projectStories(from:value)
                page = updated
                editing = false
            }.buttonStyle(.borderedProminent)
                .disabled(input == nil || page.visibleIndices.isEmpty)
                .accessibilityIdentifier("projection.apply")
        }
        if let input {
            Text("Prévia dos Stories ativos").font(.subheadline.bold())
            ForEach(page.projectionPreview(from:input)) { row in
                ProjectionRow(row:row)
            }
        }
    }
}

private struct ProjectionRow:View {
    let row:StoryPreview
    var body:some View {
        HStack(spacing:12) {
            Photo(key:row.image).frame(width:42,height:66).clipped().cornerRadius(6)
            VStack(alignment:.leading,spacing:4) {
                Text("Story \(row.position)").font(.caption).foregroundStyle(.secondary)
                Text(number(row.estimate.views)+" visualizações").font(.headline)
                Text(number(row.estimate.reach)+" pessoas · "+number(row.estimate.interactions)+" interações")
                    .font(.subheadline).foregroundStyle(.secondary)
                Text("Atividade do perfil · "+number(row.estimate.activity)).font(.caption).foregroundStyle(.secondary)
            }
        }.padding(.vertical,2)
    }
}
