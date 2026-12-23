import 'dart:async';
import 'dart:convert';
import 'package:http/http.dart' as http;
import '../models/drug_info.dart';

class DrugApiException implements Exception {
  final String message;
  DrugApiException(this.message);
}

class DrugApiService {
  static const String _baseUrl = 'https://api.fda.gov/drug/label.json';

  /// Search live OpenFDA database accurately by medicine name
  Future<List<DrugInfo>> searchDrugs(String query) async {
    final clean = query.trim().toLowerCase();
    if (clean.isEmpty) return [];

    // Map common local names (like Panadol) to their FDA active ingredient
    final searchTerm = clean.contains('panadol') ? 'acetaminophen' : clean  ;

    // Quote multi-word searches (like "vitamin d") so OpenFDA treats them as one phrase!
    final String fdaQuery = searchTerm.contains(' ')
        ? 'openfda.brand_name:"$searchTerm"+openfda.generic_name:"$searchTerm"+openfda.substance_name:"$searchTerm"'
        : 'openfda.brand_name:$searchTerm*+openfda.generic_name:$searchTerm*';

    final url = Uri.parse('$_baseUrl?search=($fdaQuery)&limit=10');

    try {
      final response = await http.get(url).timeout(const Duration(seconds: 7));

      if (response.statusCode == 200) {
        final data = jsonDecode(response.body) as Map<String, dynamic>;
        final results = (data['results'] as List<dynamic>?) ?? [];

        final parsed = results
            .map((item) => DrugInfo.fromJson(item as Map<String, dynamic>))
            .where((d) => d.brandName.isNotEmpty || d.genericName.isNotEmpty)
            .toList();

        // Keep results that actually match the first typed keyword
        final keyword = searchTerm.split(' ').first;
        final filtered = parsed.where((d) {
          final b = d.brandName.toLowerCase();
          final g = d.genericName.toLowerCase();
          return b.contains(keyword) || g.contains(keyword);
        }).toList();

        filtered.sort((a, b) {
          final aName = a.displayName.toLowerCase();
          final bName = b.displayName.toLowerCase();
          final aExact = aName == clean ? 0 : (aName.startsWith(clean) ? 1 : 2);
          final bExact = bName == clean ? 0 : (bName.startsWith(clean) ? 1 : 2);
          return aExact.compareTo(bExact);
        });
        return filtered.isNotEmpty ? filtered : parsed.take(5).toList();
      } else if (response.statusCode == 404) {
        return [];
      } else {
        throw DrugApiException('Server error (${response.statusCode}). Please retry.');
      }
    } on TimeoutException {
      throw DrugApiException('Request timed out. Check your connection and retry.');
    } catch (e) {
      if (e is DrugApiException) rethrow;
      throw DrugApiException('No internet connection or API unavailable.');
    }
  }
}