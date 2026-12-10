import 'package:flutter/material.dart';

class SkillCategory {
  final String key;
  final String label;
  final String shortLabel;
  final IconData icon;
  final List<String> skills;

  const SkillCategory({
    required this.key,
    required this.label,
    required this.shortLabel,
    required this.icon,
    required this.skills,
  });
}

/// Centralized construction, heavy machinery, engineering, and vehicle skills
/// for Job Seeker registration, profile setup, editing, and trade filters.
class ConstructionSkills {
  ConstructionSkills._();

  static const Map<String, dynamic> skillsJson = {
    'construction_and_equipment_skills': {
      'site_management_and_engineering': [
        'Site Engineer',
        'Site Supervisor',
        'Quantity Surveyor (QS)',
        'QA/QC Engineer',
        'Safety Officer (HSE)',
        'Land Surveyor',
        'Site Foreman',
      ],
      'heavy_machinery_and_equipment_operators': [
        'JCB Operator',
        'Forklift Operator',
        'Excavator (Poclain) Operator',
        'Crane Operator',
        'Grader Operator',
        'Bulldozer Operator',
        'Roller / Compactor Operator',
        'Batching Plant Operator',
      ],
      'specialized_vehicles_and_drivers': [
        'Dumper Driver',
        'Transit Mixer (TM) Driver',
        'Tipper / Hyva Driver',
        'Trailer / Low-Bed Driver',
        'Boom Placer Operator',
      ],
      'technical_and_skilled_trades': [
        'Bar Bender / Steel Fixer',
        'Shuttering Carpenter (Formwork)',
        'Rigger / Signalman',
        'Heavy Vehicle Mechanic / Diesel Mechanic',
      ],
    },
  };

  static Map<String, List<String>> get _rawMap =>
      (skillsJson['construction_and_equipment_skills'] as Map<String, dynamic>)
          .map((k, v) => MapEntry(k, List<String>.from(v as List)));

  static const List<String> generalTrades = [
    'Electrician',
    'Plumber',
    'Mason (Mistri)',
    'Carpenter',
    'Painter',
    'Welder',
    'Site Helper',
  ];

  static const List<String> educationCategories = [
    '8th Pass / Below',
    '10th Pass (SSC)',
    '12th Pass (HSC)',
    'ITI / NCVT Certificate',
    'Diploma (Civil / Mech / Elec)',
    'B.Tech / B.E. (Engineering)',
    'Graduate (B.Sc / B.A / B.Com)',
    'Safety Cert (NEBOSH / IOSH)',
  ];

  static List<SkillCategory> get categories {
    final m = _rawMap;
    return [
      SkillCategory(
        key: 'site_management_and_engineering',
        label: 'Site Management & Engineering',
        shortLabel: 'Site & Engg',
        icon: Icons.engineering_rounded,
        skills: m['site_management_and_engineering'] ?? const [],
      ),
      SkillCategory(
        key: 'heavy_machinery_and_equipment_operators',
        label: 'Heavy Machinery & Equipment Operators',
        shortLabel: 'Machinery',
        icon: Icons.precision_manufacturing_rounded,
        skills: m['heavy_machinery_and_equipment_operators'] ?? const [],
      ),
      SkillCategory(
        key: 'specialized_vehicles_and_drivers',
        label: 'Specialized Vehicles & Drivers',
        shortLabel: 'Vehicles',
        icon: Icons.local_shipping_rounded,
        skills: m['specialized_vehicles_and_drivers'] ?? const [],
      ),
      SkillCategory(
        key: 'technical_and_skilled_trades',
        label: 'Technical & Skilled Trades',
        shortLabel: 'Skilled Trades',
        icon: Icons.handyman_rounded,
        skills: m['technical_and_skilled_trades'] ?? const [],
      ),
      const SkillCategory(
        key: 'general_trades',
        label: 'General Civil & MEP Trades',
        shortLabel: 'General',
        icon: Icons.construction_rounded,
        skills: generalTrades,
      ),
    ];
  }

  static List<String> get jsonSkillsOnly => [
        for (final cat in categories.take(4)) ...cat.skills,
      ];

  static List<String> get allSkills => [
        for (final cat in categories) ...cat.skills,
      ];

  static String specialtyFor(String skill) {
    final s = skill.toLowerCase();
    if (s.contains('engineer') && s.contains('qa')) return 'Quality Control • Testing';
    if (s.contains('site engineer')) return 'Execution • Drawings • BBS';
    if (s.contains('supervisor')) return 'Crew Lead • Daily Progress';
    if (s.contains('quantity')) return 'BOQ • Billing • Estimation';
    if (s.contains('safety')) return 'HSE Audits • PPE • Toolbox';
    if (s.contains('land surveyor')) return 'Total Station • Leveling';
    if (s.contains('foreman')) return 'Shift Execution • Labor';
    if (s.contains('jcb')) return 'Backhoe Loader • Trenching';
    if (s.contains('forklift')) return 'Yard Material • Pallets';
    if (s.contains('excavator')) return 'Poclain • Earthmoving';
    if (s.contains('crane')) return 'Tower / Mobile Lifting';
    if (s.contains('grader')) return 'Road Grading • Leveling';
    if (s.contains('bulldozer')) return 'Clearing • Pushing • Earth';
    if (s.contains('roller')) return 'Soil & Asphalt Compaction';
    if (s.contains('batching')) return 'RMC Plant • Mix Control';
    if (s.contains('dumper')) return 'Site Haulage • Earthwork';
    if (s.contains('transit mixer')) return 'RMC Concrete Delivery';
    if (s.contains('tipper') || s.contains('hyva')) return 'Aggregate & Soil Tipping';
    if (s.contains('trailer')) return 'Heavy Machinery Transport';
    if (s.contains('boom placer')) return 'Concrete Pumping • High-Rise';
    if (s.contains('bar bender')) return 'TMT Rebar • BBS • Fixing';
    if (s.contains('shuttering')) return 'Formwork • Slab • Column';
    if (s.contains('rigger')) return 'Crane Signals • Rigging';
    if (s.contains('mechanic')) return 'Heavy Equipment Repair';
    if (s.contains('electrician')) return 'Wiring • Panels • Fitting';
    if (s.contains('plumber')) return 'Piping • Sanitary • Drainage';
    if (s.contains('mason')) return 'Brickwork • Plaster • Concrete';
    if (s.contains('carpenter')) return 'Woodwork • Doors • Frames';
    if (s.contains('painter')) return 'Wall Putty • Primer • Polish';
    if (s.contains('welder')) return 'Arc Welding • Fabrication';
    if (s.contains('helper')) return 'Material Handling • Assistance';
    return 'Construction Operations';
  }

  static IconData iconFor(String skill) {
    final s = skill.toLowerCase();
    if (s.contains('safety') || s.contains('qa/qc')) return Icons.verified_user_rounded;
    if (s.contains('engineer') || s.contains('surveyor') || s.contains('supervisor') || s.contains('foreman')) {
      return Icons.engineering_rounded;
    }
    if (s.contains('driver') || s.contains('dumper') || s.contains('tipper') || s.contains('trailer')) {
      return Icons.local_shipping_rounded;
    }
    if (s.contains('operator') || s.contains('crane') || s.contains('jcb') || s.contains('forklift')) {
      return Icons.precision_manufacturing_rounded;
    }
    if (s.contains('electrician')) return Icons.bolt_rounded;
    if (s.contains('plumber')) return Icons.plumbing_rounded;
    if (s.contains('mason')) return Icons.foundation_rounded;
    if (s.contains('carpenter') || s.contains('shuttering')) return Icons.carpenter_rounded;
    if (s.contains('painter')) return Icons.format_paint_rounded;
    if (s.contains('welder') || s.contains('mechanic')) return Icons.build_rounded;
    return Icons.handyman_rounded;
  }

  static List<Map<String, dynamic>> buildOptionMaps(List<String> skills) {
    return skills
        .map(
          (skill) => <String, dynamic>{
            'name': skill,
            'specialty': specialtyFor(skill),
            'icon': iconFor(skill),
          },
        )
        .toList();
  }
}
