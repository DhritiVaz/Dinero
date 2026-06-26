import SwiftUI
import SwiftData
import Charts

struct ReportsView: View {
    @Query private var transactions: [Transaction]
    @State private var vm = ReportsViewModel()

    private var cal: Calendar { Calendar.current }

    private var thisMonth: [Transaction]  { vm.thisMonthTransactions(transactions) }
    private var thisMonthExpenses: Double { thisMonth.filter { $0.type == "expense" }.reduce(0) { $0 + $1.amount } }
    private var lastMonthExpenses: Double { vm.lastMonthTransactions(transactions).filter { $0.type == "expense" }.reduce(0) { $0 + $1.amount } }

    private var biggestExpense: Transaction? {
        thisMonth.filter { $0.type == "expense" }.max { $0.amount < $1.amount }
    }
    private var dailyAverage: Double {
        let day = cal.component(.day, from: Date())
        return day > 0 ? thisMonthExpenses / Double(day) : 0
    }
    private var weekdaySpend: Double { vm.weekdayVsWeekend(from: thisMonth).weekday }
    private var weekendSpend: Double { vm.weekdayVsWeekend(from: thisMonth).weekend }
    private var categoryTotals: [(category: String, total: Double)] { vm.categoryTotals(from: thisMonth) }
    private var monthlyData: [MonthlyData] { vm.monthlyData(from: transactions) }

    private var trendVsLastMonth: Double? {
        guard lastMonthExpenses > 0 else { return nil }
        return (thisMonthExpenses - lastMonthExpenses) / lastMonthExpenses
    }

    var body: some View {
        VStack(spacing: 0) {

            // Header
            HStack {
                VStack(alignment: .leading, spacing: 1) {
                    Text("Reports")
                        .font(.app(22, weight: .semibold))
                        .tracking(-0.6)
                        .foregroundColor(.dinTextPrimary)
                    Text(Date().formatted(.dateTime.month(.wide).year()))
                        .font(.app(11))
                        .foregroundColor(.dinTextMuted)
                }
                Spacer()
                if let trend = trendVsLastMonth {
                    HStack(spacing: 4) {
                        Image(systemName: trend <= 0 ? "arrow.down.right" : "arrow.up.right")
                            .font(.system(size: 10, weight: .semibold))
                        Text("\(abs(Int(trend * 100)))% vs last month")
                            .font(.app(11, weight: .medium))
                    }
                    .foregroundColor(trend <= 0 ? .appGreenText : .appRed)
                    .padding(.horizontal, 9).padding(.vertical, 5)
                    .background(trend <= 0 ? Color.appGreenLight : Color.appRedLight)
                    .clipShape(Capsule())
                }
            }
            .padding(.horizontal, 16)
            .padding(.top, 12)
            .padding(.bottom, 10)

            Divider()

            ScrollView {
            VStack(spacing: 10) {

                // Stat cards
                HStack(spacing: 10) {
                    AppCard {
                        VStack(alignment: .leading, spacing: 4) {
                            Text("BIGGEST EXPENSE")
                                .font(.app(8, weight: .semibold)).tracking(0.8)
                                .foregroundColor(.dinTextMuted)
                            if let big = biggestExpense {
                                Text(big.amount.inrFormatted)
                                    .font(.app(18, weight: .semibold)).tracking(-0.4)
                                    .foregroundColor(.appRed)
                                Text(big.name)
                                    .font(.app(10)).lineLimit(1)
                                    .foregroundColor(.dinTextSecondary)
                            } else {
                                Text("—")
                                    .font(.app(18, weight: .semibold))
                                    .foregroundColor(.dinTextMuted)
                                Text("no expenses yet")
                                    .font(.app(10))
                                    .foregroundColor(.dinTextMuted)
                            }
                        }
                        .frame(maxWidth: .infinity, alignment: .leading)
                    }

                    AppCard {
                        VStack(alignment: .leading, spacing: 4) {
                            Text("DAILY AVERAGE")
                                .font(.app(8, weight: .semibold)).tracking(0.8)
                                .foregroundColor(.dinTextMuted)
                            Text(dailyAverage.inrFormatted)
                                .font(.app(18, weight: .semibold)).tracking(-0.4)
                                .foregroundColor(.dinTextPrimary)
                            Text("per day this month")
                                .font(.app(10))
                                .foregroundColor(.dinTextMuted)
                        }
                        .frame(maxWidth: .infinity, alignment: .leading)
                    }
                }

                // Weekday vs Weekend
                AppCard {
                    HStack {
                        VStack(alignment: .leading, spacing: 3) {
                            Text("WEEKDAYS")
                                .font(.app(8, weight: .semibold)).tracking(0.8)
                                .foregroundColor(.dinTextMuted)
                            Text(weekdaySpend.inrFormatted)
                                .font(.app(16, weight: .semibold))
                                .foregroundColor(.dinTextPrimary)
                        }
                        Spacer()
                        Divider().frame(height: 32)
                        Spacer()
                        VStack(alignment: .trailing, spacing: 3) {
                            Text("WEEKENDS")
                                .font(.app(8, weight: .semibold)).tracking(0.8)
                                .foregroundColor(.dinTextMuted)
                            Text(weekendSpend.inrFormatted)
                                .font(.app(16, weight: .semibold))
                                .foregroundColor(.dinTextPrimary)
                        }
                    }
                }

                // Monthly spending chart (fills remaining space)
                AppCard {
                    VStack(alignment: .leading, spacing: 8) {
                        Text("MONTHLY SPENDING")
                            .font(.app(8, weight: .semibold)).tracking(0.8)
                            .foregroundColor(.dinTextMuted)

                        Chart(monthlyData) { month in
                            BarMark(
                                x: .value("Month", month.label),
                                y: .value("Amount", month.total)
                            )
                            .foregroundStyle(month.isCurrent ? Color.appGreen : Color.appGreen.opacity(0.35))
                            .cornerRadius(3)
                        }
                        .frame(height: 140)
                        .chartYAxis {
                            AxisMarks { value in
                                AxisGridLine(stroke: StrokeStyle(lineWidth: 0.5))
                                    .foregroundStyle(Color.dinBorderSub)
                                AxisValueLabel {
                                    if let v = value.as(Double.self) {
                                        Text(v.inrCompact).font(.app(8)).foregroundColor(.dinTextMuted)
                                    }
                                }
                            }
                        }
                        .chartXAxis {
                            AxisMarks { value in
                                AxisValueLabel {
                                    if let v = value.as(String.self) {
                                        Text(v).font(.app(8)).foregroundColor(.dinTextMuted)
                                    }
                                }
                            }
                        }
                    }
                }
                // Top categories
                if !categoryTotals.isEmpty {
                    AppCard {
                        VStack(spacing: 0) {
                            HStack {
                                Text("BY CATEGORY")
                                    .font(.app(8, weight: .semibold)).tracking(0.8)
                                    .foregroundColor(.dinTextMuted)
                                Spacer()
                            }
                            .padding(.bottom, 10)

                            VStack(spacing: 10) {
                                ForEach(categoryTotals.prefix(5), id: \.category) { item in
                                    let style = categoryStyle(item.category)
                                    HStack(spacing: 9) {
                                        Image(systemName: categoryIcon(item.category))
                                            .font(.system(size: 10, weight: .medium))
                                            .foregroundColor(style.text)
                                            .frame(width: 24, height: 24)
                                            .background(style.background)
                                            .clipShape(Circle())
                                        Text(item.category)
                                            .font(.app(11, weight: .medium))
                                            .foregroundColor(.dinTextSecondary)
                                            .frame(width: 80, alignment: .leading)
                                            .lineLimit(1)
                                        GeometryReader { geo in
                                            let maxAmt = categoryTotals.first?.total ?? 1
                                            ZStack(alignment: .leading) {
                                                Capsule()
                                                    .fill(Color.dinBorderSub)
                                                Capsule()
                                                    .fill(style.text)
                                                    .frame(width: max(geo.size.width * (item.total / maxAmt), 5))
                                            }
                                        }
                                        .frame(height: 5)
                                        Text(item.total.inrCompact)
                                            .font(.app(11, weight: .semibold)).foregroundColor(.dinTextPrimary)
                                            .frame(width: 54, alignment: .trailing)
                                    }
                                }
                            }
                        }
                    }
                }
            }
            .padding(.horizontal, 16)
            .padding(.top, 10)
            .padding(.bottom, 100)
            }
            .scrollIndicators(.hidden)
            .scrollBounceBehavior(.basedOnSize)
        }
        .background(Color.dinBackground)
    }
}
