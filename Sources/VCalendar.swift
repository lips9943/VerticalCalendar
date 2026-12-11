//
//  VerticalCalendar.swift
//  VerticalCalendar
//
//  Created by 고혁준 on 8/18/25.
//
import UIKit
internal import Hero

#if os(iOS)
open class VCalendar: UICollectionViewController {
    private var isResetScroll: Bool = false
    private var yearview: VCYearView!
    public private(set) var loadingView: VCLoadingView!
    public var delegateForCell: CellConfigureDelegate?
    public var delegateForScroll: VCalendarDelegate?
    
    public typealias ViewModel = any VCViewModel
    open var viewModel: ViewModel
    
    public init(viewModel: ViewModel) {
        self.viewModel = viewModel
        super.init(collectionViewLayout: Self.createCompositionalLayout())
        self.yearview = VCYearView()
        self.loadingView = VCLoadingView()
    }
    
    open override func viewDidLoad() {
        super.viewDidLoad()
        self.view.hero.isEnabled = true
        self.view.hero.id = "calendar"
        self.collectionView.register(VCDayCell.self, forCellWithReuseIdentifier: VCDayCell.reuseIdentifier)
        self.collectionView.register(VCMonthReusableView.self, forSupplementaryViewOfKind: UICollectionView.elementKindSectionHeader, withReuseIdentifier: VCMonthReusableView.identifier)
        setDefaultYearView()
        setActivityIndicator()
        collectionView.showsVerticalScrollIndicator = false
        collectionView.scrollsToTop = false
    }
    
    required public init?(coder: NSCoder) {
        fatalError("init(coder:) has not been implemented")
    }
    
    @MainActor
    private func setScrollAtToday(animated: Bool = false) {
        guard let indexPath = self.viewModel.indexManager.findToday(in: self.viewModel.calendars) else { return }
        self.collectionView.scrollToItem(at: indexPath, at: .top, animated: animated)
    }
    
    @MainActor
    private func moveScrollAtMonthIndex(_ index: Int, animated: Bool = false) {
        let lastIndex = viewModel.calendars[index].days.endIndex - 1
        let indexPath = IndexPath(item: lastIndex, section: index)
        self.collectionView.scrollToItem(at: indexPath, at: .top, animated: animated)
    }
}


// MARK: - Data Source
extension VCalendar {
    open override func numberOfSections(in collectionView: UICollectionView) -> Int {
        return viewModel.calendars.count
    }
    
    open override func collectionView(_ collectionView: UICollectionView, numberOfItemsInSection section: Int) -> Int {
        viewModel.calendars[section].days.count
    }
    
    open override func collectionView(_ collectionView: UICollectionView, cellForItemAt indexPath: IndexPath) -> UICollectionViewCell {
        guard let cell = collectionView.dequeueReusableCell(withReuseIdentifier: VCDayCell.reuseIdentifier, for: indexPath) as? VCDayCell else { return UICollectionViewCell() }
        let day = viewModel.calendars[indexPath.section].days[indexPath.item]
        cell.configure(day: day)
        cell.configureToday { size, v in
            delegateForCell?.configureTodayCell(cell, canTodayViewConfigure: v, preloadSize: size)
        }
        return cell
    }
    
    open override func collectionView(_ collectionView: UICollectionView, viewForSupplementaryElementOfKind kind: String, at indexPath: IndexPath) -> UICollectionReusableView {
        guard let view = collectionView.dequeueReusableSupplementaryView(ofKind: kind,
                                                                         withReuseIdentifier: VCMonthReusableView.identifier,
                                                                         for: indexPath) as? VCMonthReusableView else { return UICollectionReusableView() }
        let month = viewModel.calendars[indexPath.section].month
        view.update(with: month)
        return view
    }
}


// MARK: - Year View Features
extension VCalendar {
    public func isYearViewActive(_ active: Bool) {
        if active {
            guard yearview == nil else { return }
            setDefaultYearView()
        } else {
            guard yearview != nil else { return }
            yearview.removeFromSuperview()
        }
    }
    
    private func setDefaultYearView() {
        self.yearview = VCYearView()
        self.yearview.configure(self.view)
    }
    
    /// Year view appears when first or last month stuck on the View
    open override func collectionView(_ collectionView: UICollectionView, willDisplay cell: UICollectionViewCell, forItemAt indexPath: IndexPath) {
        let calendar = viewModel.calendars[indexPath.section]
        guard let month = calendar.month.date.month, (month == 1 || month == 12) else { return }
        let halfOfDayIndex = calendar.days.count / 2
        if indexPath.row == halfOfDayIndex {
            self.yearview.update(with: calendar.month.date)
        }
    }
}

// MARK: - Managing Loading
extension VCalendar {
    public var isLoading: Bool {
        get { !loadingView.isHidden }
        set { loadingView.setLoading(value: newValue) }
    }
    
    public func setLoadingView(_ view: some VCLoadingView) {
        loadingView?.removeFromSuperview()
        
        view.translatesAutoresizingMaskIntoConstraints = false
        
        self.view.addSubview(view)
        NSLayoutConstraint.activate([
            view.topAnchor.constraint(equalTo: self.view.topAnchor),
            view.bottomAnchor.constraint(equalTo: self.view.bottomAnchor),
            view.leadingAnchor.constraint(equalTo: self.view.leadingAnchor),
            view.trailingAnchor.constraint(equalTo: self.view.trailingAnchor),
        ])
        
        loadingView = view
    }
    
    private func setActivityIndicator() {
        loadingView.configureIndicator()
        loadingView.configure(calendar: self)
    }
}

// MARK: - VCMonthSelectionViewController Delegate
extension VCalendar: VCMonthSelectionViewControllerDelegate {
    public func getIndexOfMonth(date: Date, viewModelIndex index: Int) {
        let monthIndex = index != 0 ? index - 1 : index
        moveScrollAtMonthIndex(monthIndex)
        yearview.update(with: date)
    }
    
    @MainActor
    public func presentMonthSelectionVC(
        cellType: VCMonthSelectionCell.Type = VCMonthSelectionCell.self,
        completion: (() -> Void)? = nil
    ) {
        let center = CGPoint(
            x: self.collectionView.bounds.midX,
            y: self.collectionView.bounds.midY
        )
        
        guard let indexPath = self.collectionView.indexPathForItem(at: center) else { return }
        let monthDate = viewModel.calendars[indexPath.section].month.date
        let vc = VCMonthSelectionViewController(viewModel: viewModel, nearDate: monthDate)
        vc.delegate = self
        vc.collectionView.register(cellType, forCellWithReuseIdentifier: cellType.identifier)
        vc.hero.isEnabled = true
        vc.hero.modalAnimationType = .fade
        vc.modalPresentationStyle = .overCurrentContext
        self.present(vc, animated: true, completion: completion)
    }
}

// MARK: - Layout
extension VCalendar {
    fileprivate static func createCompositionalLayout() -> UICollectionViewCompositionalLayout {
        let collectionHeight = UIScreen.main.bounds.height
        let rows: CGFloat = 6
        let headerHeight: CGFloat = 30
        let gridHeight: CGFloat = collectionHeight - headerHeight
        let itemHeight: CGFloat = gridHeight / rows
        let itemSize = NSCollectionLayoutSize(widthDimension: .fractionalWidth(1.0/7.0),
                                              heightDimension: .absolute(itemHeight))
        let item = NSCollectionLayoutItem(layoutSize: itemSize)
        item.contentInsets = .zero
        
        let groupSize = NSCollectionLayoutSize(widthDimension: .fractionalWidth(1.0),
                                               heightDimension: .absolute(itemHeight))
        let group = NSCollectionLayoutGroup.horizontal(layoutSize: groupSize,
                                                       repeatingSubitem: item, count: 7)
        
        let sectionGroupSize = NSCollectionLayoutSize(widthDimension: .fractionalWidth(1.0),
                                                      heightDimension: .absolute(itemHeight * rows))
        let sectionGroup = NSCollectionLayoutGroup.vertical(layoutSize: sectionGroupSize,
                                                            repeatingSubitem: group,
                                                            count: Int(rows))
        
        let section = NSCollectionLayoutSection(group: sectionGroup)
        let headerSize = NSCollectionLayoutSize(widthDimension: .fractionalWidth(1.0),
                                                heightDimension: .absolute(headerHeight))
        let sectionHeader = NSCollectionLayoutBoundarySupplementaryItem(layoutSize: headerSize,
                                                                        elementKind: UICollectionView.elementKindSectionHeader,
                                                                        alignment: .top)
        section.boundarySupplementaryItems = [sectionHeader]
        let layout = UICollectionViewCompositionalLayout(section: section)
        
        return layout
    }
}

// Scroll Delegates
extension VCalendar {
    open override func scrollViewDidScroll(_ scrollView: UIScrollView) {
        monthAndYearOnCurrentScreen()
        let y = scrollView.contentOffset.y
        // move yearView
        guard y < 0, !isResetScroll else { return }
        let date = Date()
        isResetScroll = true
        
        Task {
            self.setScrollAtToday()
            yearview.update(with: date)
            try? await Task.sleep(for: .seconds(2))
            isResetScroll = false
        }
    }
    
    /// send month and year datas to VCalendarDelegate
    private func monthAndYearOnCurrentScreen() {
        let centerPoint = CGPoint(x: collectionView.bounds.midX, y: collectionView.bounds.midY)

        guard let indexPath = collectionView.indexPathForItem(at: centerPoint) else { return }
        
        let date = viewModel.calendars[indexPath.section].month.date
        
        guard let year = date.year, let month = date.month else { return }
        
        delegateForScroll?.monthAndYearOnScreen(year: year, month: month)
    }
}

#endif

#if DEBUG
import SwiftUI

struct CalendarVCRepresentable: UIViewControllerRepresentable {
    @Binding var monthPresent: Bool
    
    func makeUIViewController(context: Context) -> some UIViewController {
        let manager = DefaultVCCalendarManager()
        let viewmodel = DefaultVCViewModel(calendarManager: manager)
        try? viewmodel.initialize()
        let vc = VCalendar(viewModel: viewmodel)
        vc.delegateForScroll = self
        return vc
    }
    
    func updateUIViewController(_ uiViewController: UIViewControllerType, context: Context) {
        guard let vc = uiViewController as? VCalendar else { return }
        if monthPresent {
            vc.presentMonthSelectionVC {
                monthPresent = false
            }
        }
    }
}

extension CalendarVCRepresentable: VCalendarDelegate {
    func monthAndYearOnScreen(year: Int, month: Int) {
        print(year, month)
    }
}

struct CalendarView: View {
    @State var monthPresent: Bool = false
    var body: some View {
        ZStack(alignment: .bottom) {
            CalendarVCRepresentable(monthPresent: $monthPresent)
    
            Button("", systemImage: "calendar") {
                if !monthPresent {
                    monthPresent = true
                }
            }
            .buttonStyle(.plain)
        }
    }
}

struct CalendarView_Preview: PreviewProvider {
    static var previews: some View {
        CalendarView()
    }
}
#endif
