import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:qr_flutter/qr_flutter.dart';

import '../../core/format.dart';
import '../../core/theme.dart';
import 'membership_data.dart';

LinearGradient tierGradient(String tier) => switch (tier) {
  'elite' => const LinearGradient(
    colors: [Color(0xFF111827), Color(0xFF4C1D95)],
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
  ),
  'premium' => const LinearGradient(
    colors: [Color(0xFFF59E0B), Color(0xFFB45309)],
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
  ),
  _ => AppColors.gradient,
};

class MembershipCard extends StatefulWidget {
  final Membership membership;
  final String tierLabel;
  const MembershipCard({
    super.key,
    required this.membership,
    required this.tierLabel,
  });
  @override
  State<MembershipCard> createState() => _MembershipCardState();
}

class _MembershipCardState extends State<MembershipCard>
    with SingleTickerProviderStateMixin {
  late final AnimationController _c = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 650),
  );
  late final Animation<double> _a = CurvedAnimation(
    parent: _c,
    curve: Curves.easeInOutCubic,
  );
  bool _flipped = false;

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  void _flip() {
    _flipped ? _c.reverse() : _c.forward();
    _flipped = !_flipped;
  }

  @override
  Widget build(BuildContext context) {
    return Center(
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 420),
        child: AspectRatio(
          aspectRatio: 1.586,
          child: GestureDetector(
            onTap: _flip,
            child: AnimatedBuilder(
              animation: _a,
              builder: (_, __) {
                final angle = _a.value * math.pi;
                final front = angle < math.pi / 2;
                return Transform(
                  alignment: Alignment.center,
                  transform: Matrix4.identity()
                    ..setEntry(3, 2, 0.0012)
                    ..rotateY(angle),
                  child: front
                      ? _Front(
                          m: widget.membership,
                          tierLabel: widget.tierLabel,
                        )
                      : Transform(
                          alignment: Alignment.center,
                          transform: Matrix4.rotationY(math.pi),
                          child: _Back(m: widget.membership),
                        ),
                );
              },
            ),
          ),
        ),
      ),
    );
  }
}

List<BoxShadow> _shadow() => [
  BoxShadow(
    color: Colors.black.withValues(alpha: 0.25),
    blurRadius: 28,
    offset: const Offset(0, 14),
  ),
];

class _Front extends StatelessWidget {
  final Membership m;
  final String tierLabel;
  const _Front({required this.m, required this.tierLabel});

  @override
  Widget build(BuildContext context) {
    const white = Colors.white;
    final soft = Colors.white.withValues(alpha: 0.75);
    return Container(
      decoration: BoxDecoration(
        gradient: tierGradient(m.tier),
        borderRadius: BorderRadius.circular(22),
        boxShadow: _shadow(),
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(22),
        child: Stack(
          children: [
            Positioned(
              right: -60,
              top: -60,
              child: CircleAvatar(
                radius: 110,
                backgroundColor: Colors.white.withValues(alpha: 0.08),
              ),
            ),
            Positioned(
              left: -40,
              bottom: -80,
              child: CircleAvatar(
                radius: 100,
                backgroundColor: Colors.white.withValues(alpha: 0.08),
              ),
            ),
            Padding(
              padding: const EdgeInsets.all(20),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      const Icon(Icons.school_rounded, color: white, size: 22),
                      const SizedBox(width: 8),
                      const Text(
                        'doxAcademy',
                        style: TextStyle(
                          color: white,
                          fontWeight: FontWeight.w800,
                          fontSize: 16,
                        ),
                      ),
                      const Spacer(),
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 10,
                          vertical: 4,
                        ),
                        decoration: BoxDecoration(
                          color: Colors.white.withValues(alpha: 0.22),
                          borderRadius: BorderRadius.circular(20),
                        ),
                        child: Text(
                          tierLabel.toUpperCase(),
                          style: const TextStyle(
                            color: white,
                            fontWeight: FontWeight.w800,
                            fontSize: 11.5,
                            letterSpacing: 1,
                          ),
                        ),
                      ),
                    ],
                  ),
                  const Spacer(),
                  FittedBox(
                    fit: BoxFit.scaleDown,
                    alignment: Alignment.centerLeft,
                    child: Text(
                      m.cardNumber,
                      style: const TextStyle(
                        color: white,
                        fontSize: 21,
                        fontWeight: FontWeight.w700,
                        letterSpacing: 2.5,
                      ),
                    ),
                  ),
                  const SizedBox(height: 10),
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.end,
                    children: [
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'TITULAIRE',
                              style: TextStyle(
                                color: soft,
                                fontSize: 10,
                                letterSpacing: 1,
                              ),
                            ),
                            Text(
                              m.holder.name,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(
                                color: white,
                                fontWeight: FontWeight.w700,
                                fontSize: 15,
                              ),
                            ),
                            const SizedBox(height: 4),
                            Text(
                              'Valable jusqu\'au ${formatDay(m.validUntil)} ${m.validUntil.year}',
                              style: TextStyle(color: soft, fontSize: 12),
                            ),
                          ],
                        ),
                      ),
                      CircleAvatar(
                        radius: 22,
                        backgroundColor: Colors.white.withValues(alpha: 0.25),
                        foregroundImage: m.holder.avatarUrl != null
                            ? NetworkImage(m.holder.avatarUrl!)
                            : null,
                        child: Text(
                          m.holder.name[0].toUpperCase(),
                          style: const TextStyle(
                            color: white,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
            if (!m.isValid)
              Positioned.fill(
                child: Container(
                  color: Colors.black.withValues(alpha: 0.55),
                  alignment: Alignment.center,
                  child: const Text(
                    'EXPIRÉE',
                    style: TextStyle(
                      color: white,
                      fontSize: 28,
                      fontWeight: FontWeight.w900,
                      letterSpacing: 4,
                    ),
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}

class _Back extends StatelessWidget {
  final Membership m;
  const _Back({required this.m});

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: const Color(0xFF141726),
        borderRadius: BorderRadius.circular(22),
        boxShadow: _shadow(),
      ),
      padding: const EdgeInsets.all(18),
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.all(8),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(14),
            ),
            child: QrImageView(
              data: m.cardNumber,
              size: 120,
              padding: EdgeInsets.zero,
            ),
          ),
          const SizedBox(width: 18),
          Expanded(
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'Carte de membre',
                  style: TextStyle(
                    color: Colors.white,
                    fontWeight: FontWeight.w800,
                    fontSize: 16,
                  ),
                ),
                const SizedBox(height: 6),
                Text(
                  m.cardNumber,
                  style: const TextStyle(
                    color: Colors.white70,
                    letterSpacing: 1.5,
                  ),
                ),
                const SizedBox(height: 10),
                const Text(
                  'Présente ce QR code pour faire vérifier ta carte.',
                  style: TextStyle(
                    color: Colors.white54,
                    fontSize: 12,
                    height: 1.4,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
