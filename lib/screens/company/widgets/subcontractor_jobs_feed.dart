import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../core/constants/app_colors.dart';
import '../../../core/models/models.dart';
import '../../../core/widgets/sheets/app_modal_sheet.dart';
import '../../../features/bloc/worker_blocs.dart';
import '../../home/widgets/home_job_card.dart';
import '../../home/widgets/job_details_sheet.dart';

/// Company job feed shown to Subcontractors (who are individuals here).
///
/// Lists every published company job and reuses the normal job-seeker
/// details/apply flow, so applications reach the company and its HR team.
class SubcontractorJobsFeed extends StatefulWidget {
  const SubcontractorJobsFeed({super.key});

  @override
  State<SubcontractorJobsFeed> createState() => _SubcontractorJobsFeedState();
}

class _SubcontractorJobsFeedState extends State<SubcontractorJobsFeed> {
  final _searchCtrl = TextEditingController();
  String _query = '';

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      context.read<JobsCubit>().load();
    });
  }

  @override
  void dispose() {
    _searchCtrl.dispose();
    super.dispose();
  }

  void _openJob(BuildContext context, Job job) {
    showSmoothModalSheet(
      context: context,
      builder: (_) => JobDetailsSheet(job: job),
    );
  }

  @override
  Widget build(BuildContext context) {
    return BlocBuilder<JobsCubit, LoadState<List<Job>>>(
      builder: (context, state) {
        final allJobs = state is Loaded<List<Job>> ? state.data : <Job>[];
        final q = _query.trim().toLowerCase();
        final jobs = allJobs.where((j) {
          if (q.isEmpty) return true;
          return j.title.toLowerCase().contains(q) ||
              j.company.toLowerCase().contains(q) ||
              j.location.toLowerCase().contains(q) ||
              j.skills.any((s) => s.toLowerCase().contains(q));
        }).toList();

        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Container(
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: AppColors.border),
              ),
              child: TextField(
                controller: _searchCtrl,
                textInputAction: TextInputAction.search,
                onChanged: (v) => setState(() => _query = v),
                decoration: InputDecoration(
                  hintText: 'Search company jobs, trade, city...',
                  hintStyle: const TextStyle(
                    fontSize: 13.5,
                    color: AppColors.textMuted,
                  ),
                  prefixIcon: const Icon(
                    Icons.search_rounded,
                    color: AppColors.textSecondary,
                    size: 20,
                  ),
                  suffixIcon: _query.isEmpty
                      ? null
                      : IconButton(
                          icon: const Icon(
                            Icons.clear,
                            size: 18,
                            color: AppColors.textSecondary,
                          ),
                          onPressed: () {
                            _searchCtrl.clear();
                            setState(() => _query = '');
                          },
                        ),
                  border: InputBorder.none,
                  contentPadding: const EdgeInsets.symmetric(
                    horizontal: 14,
                    vertical: 12,
                  ),
                ),
              ),
            ),
            const SizedBox(height: 14),
            if (state is Idle<List<Job>> || state is Loading<List<Job>>)
              const Padding(
                padding: EdgeInsets.symmetric(vertical: 40),
                child: Center(child: CircularProgressIndicator()),
              )
            else if (state is Failed<List<Job>>)
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 32),
                child: Center(
                  child: Column(
                    children: [
                      Text(
                        state.message,
                        textAlign: TextAlign.center,
                        style: const TextStyle(
                          fontSize: 13.5,
                          color: AppColors.textSecondary,
                        ),
                      ),
                      const SizedBox(height: 8),
                      TextButton(
                        onPressed: () => context.read<JobsCubit>().load(),
                        child: const Text(
                          'Retry',
                          style: TextStyle(
                            color: AppColors.primary,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              )
            else if (jobs.isEmpty)
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 40),
                child: Center(
                  child: Column(
                    children: [
                      const Icon(
                        Icons.work_off_outlined,
                        size: 44,
                        color: AppColors.textMuted,
                      ),
                      const SizedBox(height: 10),
                      Text(
                        q.isEmpty
                            ? 'No subcontractor job posts yet'
                            : 'No matching jobs found',
                        style: const TextStyle(
                          fontSize: 15,
                          fontWeight: FontWeight.w600,
                          color: AppColors.dark,
                        ),
                      ),
                      if (q.isEmpty) ...[
                        const SizedBox(height: 4),
                        const Text(
                          'Company jobs appear here when posted for subcontractors.',
                          textAlign: TextAlign.center,
                          style: TextStyle(
                            fontSize: 12.5,
                            color: AppColors.textSecondary,
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
              )
            else
              ...jobs.map(
                (j) => HomeJobCard(
                  job: j,
                  onTap: () => _openJob(context, j),
                  onSaveToggle: () {
                    if (j.saved) {
                      context.read<JobsCubit>().unsave(j.id);
                    } else {
                      context.read<JobsCubit>().save(j.id);
                    }
                  },
                ),
              ),
          ],
        );
      },
    );
  }
}
