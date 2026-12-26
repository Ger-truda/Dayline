import SwiftUI

// MARK: - 1. Менеджер Анимации (ДВИГАТЕЛЬ)
// Этот класс отвечает за то, чтобы фаза всегда менялась, пока мы смотрим.
class AnimationEngine: ObservableObject {
    let objectWillChange: ObservableObjectPublisher
    
    // Phase - это движущаяся переменная от 0.0 до 1.0, наш цикл.
    @Published var phase: Double = 0.0
    
    private var timer: Timer?
    
    let timerInterval: Double = 1.0 / 60.0 // Обновление 60 раз в секунду = очень гладко
    
    init() {
        // Начинаем таймер, который будет запускать обновление фазы
        startAnimationTimer()
    }
    
    deinit {
        // Обязательно отключаем таймер, когда объект уничтожается
        stopAnimationTimer()
    }
    
    private func startAnimationTimer() {
        // Запускаем таймер, который каждые таймерный интервал будет выполнять задачу
        timer = Timer.scheduledTimer(interval: timerInterval, repeats: true) { [weak self] _ in
            // Здесь мы обновляем фазу, заставляя анимацию двигаться
            self?.phase += 0.001 // Небольшое, плавное увеличение
            if self?.phase > 1.0 {
                self?.phase = 0.0 // Цикл завершен, сбрасываем фазу
            }
        }
        RunLoop.current.add(timer!, forMode: .common)
    }
    
    private func stopAnimationTimer() {
        timer?.invalidate()
    }
}

// MARK: - 2. Отображение (Внешний вид)
struct AnimatedBackgroundView: View {
    
    // Внедряем наш движок анимации в представление
    @ObservedObject var engine = AnimationEngine()
    
    // Вычисляемые свойства, которые зависят от движущейся фазы
    // Они берут phase и переводят ее в понятные для SwiftUI значения (масштаб, поворот).
    var scaleFactor: CGFloat {
        // Используем синусоиду, чтобы создать плавное колебание вокруг базового масштаба (1.0)
        return 1.0 + (sin(engine.phase * 5) * 0.1) // Колеблется между 0.9 и 1.1
    }
    
    var rotationAngle: Double {
        // Медленное, но постоянное вращение в зависимости от фазы
        return Double(engine.phase) * 360 * 0.5
    }

    var body: some View {
        ZStack {
            // --- БАЗА ---
            LinearGradient(
                colors: [
                    Color(red: 0.95, green: 1.0, blue: 1.0), // Чистота
                    Color(red: 0.85, green: 0.95, blue: 1.0)  // Глубина
                ],
                startPoint: .topLeading,
                endPoint: .bottomTrailing
            )
            
            // --- АНИМАЦИЯ ---
            // Мы анимируем не сам радиант, а наши масштабирующие и вращающие свойства
            Circle()
                .fill(Color.blue.opacity(0.3))
                .scaleEffect(scaleFactor) // Движение масштаба
                .rotationEffect(.degrees(rotationAngle)) // Движение вращения
                .frame(width: 500, height: 500)
                .animation(.linear(duration: 90).repeatForever(autoreverses: true), value: scaleFactor)
        }
        .ignoresSafeArea()
    }
}
