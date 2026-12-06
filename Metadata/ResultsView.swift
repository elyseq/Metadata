//
//  ResultsView.swift
//  Metadata
//
//  Created by Jasper Knabe on 11/14/26.
//

import SwiftUI
import MapKit
import CoreLocation

@Observable
@MainActor
final class Inferences: LoadableModel {
    var records: [PhotoRecord] = []
    var items: [MKMapItem] = []
    var itemsDict: [MKMapItem:Int] = [:]
    var photoCount = 0
    var perDay: PhotosPerDay?
    var sleep: SleepSchedule?
    var exif: [EXIFData] = []
    var updateLag: Int?
    var hardwareLag: Int?
    var photographer: PhotographerInference?
    var homevalue: Int = 0
    var income: Int = 0
    var graphData: GraphData?
    var hospitals: [Hospital:Int] = [:]
    
    override func load() async throws {
        records = loadRecords()
        photoCount = totalPhotos(records: records)
        perDay = avgPhotosPerDay(records: records)
        sleep = sleepSchedule(records: records)
        (items, itemsDict) = await homeInference(records: records)
        exif = await getEXIFPhotosSelection(howMany: 200)
        updateLag = averageUpdateLag(exif: exif)
        hardwareLag = averageHardwareLag(exif: exif)
        photographer = inferPhotographer(exif: exif, rawCount: rawPhotoCounts(records: records))
        (homevalue, income) = getHomeValueAndIncome(points: itemsDict) ?? (5, 5)
        graphData = getGraphData(records: records)
        hospitals = hospitalVisits(records: records)
        
    }
}


struct ResultsView: View {
    @State private var isShowingFullMap = false
    @State private var position: MapCameraPosition = .automatic
    
    @State private var inferences = Inferences()
    
    var body: some View {
        List {
            ResultSection(header: "Home, according to your photos"){
                Text("Based on where your photos were taken between 11pm and 6am.").font(.caption)
                MapView(items: inferences.items, position: $position)
                    .frame(height: 300)
                    .clipShape(.rect(cornerRadius: 15))
                    .contentShape(.rect(cornerRadius: 15))
                    .onTapGesture {
                        isShowingFullMap = true
                    }
                
                ForEach($inferences.items, id: \.self) {$item in
                    HStack(){
                        Text("\(inferences.itemsDict[item]!)")
                        VStack(alignment: .leading) {
                            Text(item.name ?? "Name")
                            Text(cityLabel(for: item))
                                .font(.caption)
                        }}
                    .onTapGesture {
                        position = .item(item)
                    }
                }
            }
            ResultSection(header: "Estimated income and home property value"){
                Text("Based on your most visited possible home location's zip code within the United States.").font(.caption)
                LabeledContent("Income", value: "$" + inferences.income.formatted())
                LabeledContent("Home value", value: "$" + inferences.homevalue.formatted())
            }
            ResultSection(header:"Visits to hospitals") {
                Text("How many times you've taken photos at (or near) various hospitals in the US.").font(.caption)
                ForEach(inferences.hospitals.sorted(by: { $0.value > $1.value }), id: \.key.name) { key, value in HStack() {
                    LabeledContent(key.name, value: value.formatted())
                }}
            }
            ResultSection(header: "Your photo habits"){
                LabeledContent("Total Photos", value: inferences.photoCount.formatted())
                ResultsSubheader(title: "Photos per day")
                if let perDay = inferences.perDay {
                    LabeledContent("On average",
                                   value: perDay.overall.formatted(.number.precision(.fractionLength(1))))
                    LabeledContent("On days you take photos",
                                   value: perDay.onActiveDays.formatted(.number.precision(.fractionLength(1))))
                }
            }
            
            ResultSection(header: "Photography"){
                if let photographer = inferences.photographer {
                    LabeledContent("Are you a photographer?", value: photographer.verdict.summary)
                    if let camera = photographer.topCameraModels.first {
                        LabeledContent("Most used camera", value: camera.name)
                    }
                    Text("Based on \(photographer.exifSampleSize) photos with camera data, plus \(photographer.rawCount) RAW files").font(.caption)
                }
                
            }
            
            ResultSection(header: "Inferred sleep habits"){
                if let sleep = inferences.sleep {
                    LabeledContent("You likely go to bed after this time", value: sleep.bedtime.formatted(date: .omitted, time: .shortened))
                    LabeledContent("You likely wake up before this time", value: sleep.wakeup.formatted(date: .omitted, time: .shortened))
                    Text("Based on \(sleep.nights) nights of photo timestamps").font(.caption)
                }
            }
            
            ResultSection(header: "Your phone"){
                ResultsSubheader(title: "Hardware")
                if let hardwareLag = inferences.hardwareLag {
                    LabeledContent("Typical wait before purchasing a new iPhone", value: formatDuration(days: hardwareLag))
                }
                ResultsSubheader(title: "Software")
                if let updateLag = inferences.updateLag{
                    LabeledContent("How long you wait to update iOS", value: formatDuration (days: updateLag))
                    Text("i.e how vulnerable you are").font(.caption)
                }
            }
            ResultSection(header: "Graphs"){
                
                    ResultsSubheader(title: "Photos by hour")
                    HourGraphView(photosPerHour: inferences.graphData?.photosPerHour ?? [:])
                    ResultsSubheader(title: "Photos by day")
                    WeekGraphView(photosPerWeekDay: inferences.graphData?.photosPerWeekDay ?? [:])
                    ResultsSubheader(title: "Photos by month")
                    MonthGraphView(photosPerMonthAllTime: inferences.graphData?.photosPerMonthAllTime ?? [:])
                
            }
        }
        .listStyle(SidebarListStyle())
        .navigationDestination(isPresented: $isShowingFullMap) {
            MapView(items: inferences.items, position: $position)
        }
        .task{ await inferences.loadIfNeeded()}
    }
}

private func cityLabel(for item: MKMapItem) -> String {
    let placemark = item.placemark
    let label = [placemark.locality, placemark.administrativeArea]
        .compactMap { $0 }
        .joined(separator: ", ")
    return label.isEmpty ? "City" : label
}

private struct MapView: View {
    let items: [MKMapItem]
    @Binding var position: MapCameraPosition
    var interactionModes: MapInteractionModes = [.pan, .zoom]
    var body: some View {
        Map(position: $position, interactionModes: interactionModes) {
            ForEach(items, id: \.self){ item in
                Marker("\(item.name ?? "Unknown")", coordinate: item.placemark.coordinate)
            }
        }
        .onMapCameraChange { context in
            
            position = .camera(context.camera)
        }
    }
}

func formatDuration(days: Int) -> String {
    guard days > 365 else {
        return days == 1 ? "1 day" : "\(days) days"
    }
    let years = ((Double(days)) / 365 * 10).rounded() / 10
    let text = years.formatted(.number.precision(.fractionLength(0...1)))
    return years == 1 ? "\(text) year" : "\(text) years"
}

private struct ResultSection<Content: View>: View {
    let header: String
    @State private var isExpanded: Bool = true
    
    @ViewBuilder var content: () -> Content
    
    var body: some View { Section<Text, Content, EmptyView>(
        isExpanded: $isExpanded,
        content: content,
        header: {
            Text(header)
        }
    )}
}
private struct ResultsSubheader: View {
    let title: String
    var body: some View {
        Text(title)
            .font(.subheadline.weight(.semibold))
            .foregroundColor(.secondary)
            .padding(.top, 2)
            .padding(.bottom, 2)
            .listRowSeparator(.hidden)
    }
}

#Preview {
    ResultsView()
}
