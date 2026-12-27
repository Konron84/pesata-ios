// Pesata. Copyright (C) 2026 Konron84
// SPDX-License-Identifier: GPL-3.0-or-later

import SwiftUI

struct AboutView: View {
    static let version = Bundle.main.infoDictionary?["CFBundleShortVersionString"] as? String ?? "?"

    private static let page = URL(string: "https://github.com/Konron84/pesata-ios")!
    private static let research = URL(string: "https://github.com/piggei/laica-ps7002-ble-research")!
    private static let homeAssistant = URL(string: "https://github.com/giazack/Laica-BLE-Scale")!

    var body: some View {
        Form {
            Section {
                LabeledContent("Versione", value: Self.version)
                Link("Pagina GitHub e codice sorgente", destination: Self.page)
            }
            Section("Avvertenze") {
                Text("Pesata non è un dispositivo medico. Non usarla per diagnosi, terapie o decisioni sulla salute: rivolgiti a un medico.")
                Text("La composizione corporea è una stima. Chi porta un pacemaker o altri dispositivi impiantati non deve usare la misura dell'impedenza; segui sempre il manuale della bilancia.")
                Text("Progetto amatoriale scritto interamente da un'intelligenza artificiale e fornito così com'è, senza garanzie. Nei limiti consentiti dalla legge, gli autori non rispondono di danni, perdita di dati o valori errati.")
            }
            Section("Marchi") {
                Text("Progetto indipendente e non commerciale, non affiliato, sponsorizzato o approvato da Laica S.p.A. o YoHealth. I nomi appartengono ai rispettivi titolari e sono usati solo per indicare la compatibilità.")
            }
            Section("Privacy") {
                Text("Pesata non invia dati a nessuno. Le pesate restano sull'iPhone e, se li attivi, in Apple Salute e nella cartella di backup.")
            }
            Section("Licenza") {
                Text("Copyright © 2026 Konron84. Software libero con licenza GNU GPL v3 o successiva, senza alcuna garanzia. Puoi ridistribuirlo alle condizioni della licenza.")
                Link("Testo della GNU GPL v3", destination: URL(string: "https://www.gnu.org/licenses/gpl-3.0.html")!)
                NavigationLink("Licenze di terzi") {
                    ScrollView {
                        Text(verbatim: Self.thirdParty).font(.footnote).textSelection(.enabled)
                            .frame(maxWidth: .infinity, alignment: .leading).padding()
                    }
                    .navigationTitle("Licenze di terzi")
                }
            }
            Section {
                Link(destination: Self.research) { Text(verbatim: "piggei/laica-ps7002-ble-research") }
                Link(destination: Self.homeAssistant) { Text(verbatim: "giazack/Laica-BLE-Scale") }
            } header: {
                Text("Crediti")
            } footer: {
                Text("Pesata è nata da questi due progetti, che sono indipendenti dall'app. Realizzata interamente con Claude Opus 5.6 (Anthropic), tramite Claude Code.")
            }
        }
        .navigationTitle("Informazioni")
        .navigationBarTitleDisplayMode(.inline)
    }

    /// Testo legale: resta in inglese, identico all'originale.
    private static let thirdParty = """
    Protocol and body composition formulas:
    https://github.com/piggei/laica-ps7002-ble-research

    MIT License

    Copyright (c) 2026 PJ and contributors

    Permission is hereby granted, free of charge, to any person obtaining a copy
    of this software and associated documentation files (the "Software"), to deal
    in the Software without restriction, including without limitation the rights
    to use, copy, modify, merge, publish, distribute, sublicense, and/or sell
    copies of the Software, and to permit persons to whom the Software is
    furnished to do so, subject to the following conditions:

    The above copyright notice and this permission notice shall be included in all
    copies or substantial portions of the Software.

    THE SOFTWARE IS PROVIDED "AS IS", WITHOUT WARRANTY OF ANY KIND, EXPRESS OR
    IMPLIED, INCLUDING BUT NOT LIMITED TO THE WARRANTIES OF MERCHANTABILITY,
    FITNESS FOR A PARTICULAR PURPOSE AND NONINFRINGEMENT. IN NO EVENT SHALL THE
    AUTHORS OR COPYRIGHT HOLDERS BE LIABLE FOR ANY CLAIM, DAMAGES OR OTHER
    LIABILITY, WHETHER IN AN ACTION OF CONTRACT, TORT OR OTHERWISE, ARISING FROM,
    OUT OF OR IN CONNECTION WITH THE SOFTWARE OR THE USE OR OTHER DEALINGS IN THE
    SOFTWARE.
    """
}
