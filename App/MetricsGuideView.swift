// Pesata. Copyright (C) 2026 Konron84
// SPDX-License-Identifier: GPL-3.0-or-later

import SwiftUI

struct MetricsGuideView: View {
    var body: some View {
        List {
            Section {
                row("BMI", "Il peso diviso per il quadrato dell'altezza in metri. Non distingue tra grasso e muscolo.")
                row("Grasso", "La parte del peso data dal grasso.")
                row("Muscolo", "La parte del peso data dai muscoli.")
                row("Acqua", "La parte del peso data dall'acqua. Cambia molto nella giornata.")
                row("Massa magra", "Il peso senza il grasso: muscoli, ossa, organi e acqua.")
                row("Massa ossea", "Una stima del peso dei minerali nelle ossa.")
                row("Grasso viscerale", "Una stima del grasso attorno agli organi dell'addome.")
                row("Metabolismo", "Le calorie che il corpo consuma in un giorno a riposo.")
                row("Età corporea", "Un indice ricavato dalle altre misure, non un dato medico.")
            } footer: {
                Text("La bilancia misura il peso e l'impedenza, cioè la resistenza del corpo a una debole corrente elettrica. Il resto è stimato da questi valori insieme a sesso, età e altezza: conta più l'andamento nel tempo che il singolo numero.")
            }
        }
        .navigationTitle("Significato delle misure")
        .navigationBarTitleDisplayMode(.inline)
    }

    private func row(_ title: LocalizedStringKey, _ text: LocalizedStringKey) -> some View {
        VStack(alignment: .leading, spacing: 4) {
            Text(title).font(.headline)
            Text(text).foregroundStyle(.secondary)
        }
        .accessibilityElement(children: .combine)
    }
}
