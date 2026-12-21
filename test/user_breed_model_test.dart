import 'package:flutter_test/flutter_test.dart';
import 'package:vet_plus/models/breed.dart';
import 'package:vet_plus/models/user.dart';

void main() {
  group('UserRegistration', () {
    test('serializes only the registration fields', () {
      const registration = UserRegistration(
        name: 'Ana Silva',
        email: 'ana@example.com',
        password: 'GoodPass1',
      );

      expect(registration.toJson(), {
        'name': 'Ana Silva',
        'email': 'ana@example.com',
        'password': 'GoodPass1',
      });
    });
  });

  group('UserResponse', () {
    test('parses and serializes response fields without a password', () {
      final response = UserResponse.fromJson({
        'id': 'user-1',
        'email': 'ana@example.com',
        'name': 'Ana Silva',
        'is_active': true,
        'is_admin': false,
        'created_at': '2026-12-16T00:00:00',
        'updated_at': null,
      });

      expect(response.id, 'user-1');
      expect(response.email, 'ana@example.com');
      expect(response.name, 'Ana Silva');
      expect(response.isActive, isTrue);
      expect(response.isAdmin, isFalse);
      expect(response.updatedAt, isNull);
      expect(response.toJson().containsKey('password'), isFalse);
    });
  });

  group('Breed', () {
    test('preserves API id and nested JSON maps and lists', () {
      final json = {
        '_id': 'breed-1',
        'name': 'Holandesa',
        'type': 'Taurina',
        'predominant_colors': ['Preto e branco'],
        'temperament': 'Calmo',
        'morphology': {
          'withers_height': {'male': 145, 'female': 135},
          'body_length': 160,
          'average_weight': {'male': 900.0, 'female': 650.0},
          'longevity': 12,
          'size': 'Grande',
        },
        'production': {
          'annual_average': 9000,
          'daily_peak': 45,
          'fat': 3.8,
          'protein': 3.2,
          'lactations': 5.0,
          'lactation_cycle_time': 305,
        },
        'reproduction': {
          'age_first_calving': 24,
          'calving_interval': 13,
          'conception_rate': 0.6,
          'calving_ease_index': 'Fácil',
        },
        'adaptation': {
          'heat_resistance': 'Média',
          'parasite_resistance': 'Média',
          'stress_resistance': 'Alta',
          'ideal_environment': 'Temperado',
          'thermal_sensitivity': 'Média',
        },
        'health': {
          'mastitis_incidence': 0.1,
          'hoof_problems_incidence': 0.05,
          'ketosis_susceptibility': 'Baixa',
          'average_scc': 100000,
        },
        'efficiency': {
          'feed_conversion_ratio': 1.4,
          'energy_efficiency': 'Alta',
          'maintenance_cost': 'Médio',
        },
      };

      final breed = Breed.fromJson(json);

      expect(breed.id, 'breed-1');
      expect(breed.name, 'Holandesa');
      expect(breed.toJson(), {...json, 'version': 1});
      expect(breed.toJson()['predominant_colors'], ['Preto e branco']);
      expect(
        (breed.toJson()['morphology']
            as Map<String, dynamic>)['withers_height'],
        {'male': 145, 'female': 135},
      );
    });
  });
}
