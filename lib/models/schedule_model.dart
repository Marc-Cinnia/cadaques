import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'package:valdeiglesias/constants/app_constants.dart';
import 'package:valdeiglesias/dtos/interest_place.dart';
import 'package:valdeiglesias/dtos/place.dart';
import 'package:valdeiglesias/dtos/event.dart';
import 'package:valdeiglesias/models/app_model.dart';

import 'package:valdeiglesias/utils/content_validator.dart';
import 'package:valdeiglesias/utils/date_formatter.dart';

class ScheduleModel extends AppModel with ChangeNotifier {
  ScheduleModel() {
    _setSchedule();
  }

  final Map<String, List<Event>> _events = {};
  final Map<String, List<Event>> _eventsEn = {};

  List<Event> _eventSchedule = [];

  List<Event> get eventSchedule => _eventSchedule;

  Map<String, List<Event>> get schedule => _events;
  Map<String, List<Event>> get scheduleEn => _eventsEn;
  bool get hasData => _events.isNotEmpty && _eventsEn.isNotEmpty;

  void _setSchedule() async {
    final response = await http.get(
      Uri.parse(AppConstants.currentSchedule),
    );

    final responseEn = await http.get(
      Uri.parse(AppConstants.currentScheduleEn),
    );

    if (response.statusCode == AppConstants.success) {
      List<dynamic> body = jsonDecode(response.body);
      Set<int> months = _monthsOfEvents(body);
      List<MapEntry<String, List<Event>>> entries = [];

      for (int month in months) {
        List<Event> items = _eventsByMonth(month, body);
        entries.add(MapEntry(AppConstants.months[month]!, items));
        _eventSchedule.addAll(items);
      }

      _events.addEntries(entries);
      notifyListeners();
    }

    if (responseEn.statusCode == AppConstants.success) {
      List<dynamic> body = jsonDecode(responseEn.body);
      Set<int> monthsEn = _monthsOfEvents(body);
      List<MapEntry<String, List<Event>>> entriesEn = [];

      for (int month in monthsEn) {
        List<Event> items = _eventsByMonth(month, body);
        entriesEn.add(MapEntry(AppConstants.monthsEn[month]!, items));
      }

      _eventsEn.addEntries(entriesEn);
      notifyListeners();
    }
  }

  Future<Map<String, List<Event>>> getSchedule() async {
    final scheduleResponse = await http.get(
      Uri.parse(AppConstants.currentSchedule),
    );

    if (scheduleResponse.statusCode == AppConstants.success) {
      List<dynamic> body = jsonDecode(scheduleResponse.body);
      Set<int> months = _monthsOfEvents(body);
      List<MapEntry<String, List<Event>>> entries = [];

      for (int month in months) {
        List<Event> items = _eventsByMonth(month, body);
        entries.add(MapEntry(AppConstants.months[month]!, items));
      }

      _events.addEntries(entries);
    }

    return _events;
  }

  Set<int> _monthsOfEvents(List<dynamic> events) {
    Set<int> months = {};

    for (var event in events) {
      DateTime endDate = DateTime.parse(
        event[AppConstants.scheduleEndDate].first[AppConstants.valueKey],
      );

      if (endDate.isAfter(DateTime.now())) {
        months.add(DateTime.parse(
          event[AppConstants.scheduleStartDate].first[AppConstants.valueKey],
        ).month);
      }
    }

    return months;
  }

  List<Event> _eventsByMonth(int currentMonth, List<dynamic> events) {
    List<Event> eventsByMonth = [];

    for (var event in events) {
      DateTime startDate = DateTime.parse(
        event[AppConstants.scheduleStartDate].first[AppConstants.valueKey],
      );
      DateTime endDate = DateTime.parse(
        event[AppConstants.scheduleEndDate].first[AppConstants.valueKey],
      );

      if (endDate.isAfter(DateTime.now())) {
        if (startDate.month == currentMonth) {
          eventsByMonth.add(getPlace(event) as Event);
        }
      }
    }

    return eventsByMonth;
  }

  List<String> _getUrls(List<dynamic> items) {
    final List<String> urls = [];

    if (items.isNotEmpty) {
      for (var item in items) {
        urls.add(item[AppConstants.urlKey]);
      }
    }

    return urls;
  }

  @override
  List<InterestPlace> getInterestPlaces(List<dynamic> places) {
    List<InterestPlace> mappedPlaces = [];

    mappedPlaces.addAll(
      places.map(
        (place) {
          return InterestPlace(
            latitude: ContentValidator.location(
              place[AppConstants.scheduleLocation],
            ).latitude,
            longitude: ContentValidator.location(
              place[AppConstants.scheduleLocation],
            ).longitude,
            name: place[AppConstants.titleKey].first[AppConstants.valueKey],
            nameEn: place[AppConstants.titleKey].first[AppConstants.valueKey],
            imageUrl: place[AppConstants.scheduleMainImage]
                .first[AppConstants.urlKey],
            description: place[AppConstants.scheduleShortDesc]
                .first[AppConstants.valueKey],
            descriptionEn: place[AppConstants.scheduleShortDesc]
                .first[AppConstants.valueKey],
            placeForDetail: getPlace(place),
          );
        },
      ).toList(),
    );

    return mappedPlaces;
  }

  @override
  Place getPlace(place) {
    DateTime startDate = DateTime.parse(
      place[AppConstants.scheduleStartDate].first[AppConstants.valueKey],
    );

    DateTime endDate = DateTime.parse(
      place[AppConstants.scheduleEndDate].first[AppConstants.valueKey],
    );

    return Event(
      placeId: place[AppConstants.nIdKey].first[AppConstants.valueKey],
      placeName: place[AppConstants.titleKey].first[AppConstants.valueKey],
      placeNameEn: place[AppConstants.titleKey].first[AppConstants.valueKey],
      eventAddress:
          place[AppConstants.scheduleAddress].first[AppConstants.valueKey],
      shortDescription:
          place[AppConstants.scheduleShortDesc].first[AppConstants.valueKey],
      startDate: DateFormatter.format(startDate),
      startDay: startDate.day.toString(),
      endDate: DateFormatter.format(endDate),
      mainImageUrl:
          place[AppConstants.scheduleMainImage].first[AppConstants.urlKey],
      longDescription: place[AppConstants.scheduleLongDescription]
          .first[AppConstants.valueKey],
      latitude: ContentValidator.location(place[AppConstants.scheduleLocation])
          .latitude,
      longitude: ContentValidator.location(place[AppConstants.scheduleLocation])
          .longitude,
      imageGallery: _getUrls(place[AppConstants.scheduleImageGallery]),
      pdfUrl: ContentValidator.url(place[AppConstants.schedulePdf]),
      placeType: AppConstants.eventApiType,
      placeTypeEn: AppConstants.eventApiType,
      startDt: startDate,
      endDt: endDate,
      startTime: TimeOfDay(hour: startDate.hour, minute: startDate.minute),
      endTime: TimeOfDay(hour: endDate.hour, minute: endDate.minute),
    );
  }
}
