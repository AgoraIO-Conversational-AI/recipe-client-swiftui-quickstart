import SwiftUI

struct LandingView: View {
    @State private var vm = CallViewModel()

    var body: some View {
        Group {
            if vm.phase == .inCall {
                CallView(vm: vm)
            } else {
                landing
            }
        }
    }

    private var landing: some View {
        VStack(spacing: 24) {
            Spacer()
            Image(systemName: "waveform.circle.fill")
                .font(.system(size: 72))
                .foregroundStyle(.tint)
            Text("Agora Voice Agent")
                .font(.largeTitle.bold())
            Text("A SwiftUI quickstart. Tap connect and start talking.")
                .font(.subheadline)
                .foregroundStyle(.secondary)
                .multilineTextAlignment(.center)
                .padding(.horizontal)

            if case let .error(message) = vm.phase {
                Text(message)
                    .font(.footnote)
                    .foregroundStyle(.white)
                    .padding()
                    .frame(maxWidth: .infinity)
                    .background(.red, in: RoundedRectangle(cornerRadius: 12))
                    .padding(.horizontal)
            }

            Spacer()

            Button {
                Task { await vm.connect() }
            } label: {
                HStack {
                    if vm.phase == .connecting {
                        ProgressView().tint(.white)
                        Text("Connecting…")
                    } else {
                        Image(systemName: "phone.fill")
                        Text("Connect")
                    }
                }
                .font(.headline)
                .frame(maxWidth: .infinity)
                .padding()
                .background(.tint, in: RoundedRectangle(cornerRadius: 14))
                .foregroundStyle(.white)
            }
            .disabled(vm.phase == .connecting)
            .padding()
        }
    }
}
