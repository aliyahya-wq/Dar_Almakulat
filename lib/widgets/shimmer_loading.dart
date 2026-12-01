import 'package:flutter/material.dart';
import 'package:shimmer/shimmer.dart';

class ShimmerLoading extends StatelessWidget {
  final double width;
  final double height;
  final double borderRadius;

  const ShimmerLoading({
    super.key,
    required this.width,
    required this.height,
    this.borderRadius = 8,
  });

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return Shimmer.fromColors(
      baseColor: isDark ? const Color(0xFF26262B) : Colors.grey.shade300,
      highlightColor: isDark ? const Color(0xFF383842) : Colors.grey.shade100,
      child: Container(
        width: width,
        height: height,
        decoration: BoxDecoration(
          color: isDark ? const Color(0xFF1E1E22) : Colors.white,
          borderRadius: BorderRadius.circular(borderRadius),
        ),
      ),
    );
  }
}

class RecipeCardShimmer extends StatelessWidget {
  const RecipeCardShimmer({super.key});

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final cardCol = isDark ? const Color(0xFF1E1E22) : Colors.white;
    final blockCol = isDark ? const Color(0xFF2E2E35) : Colors.grey.shade200;
    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      child: Shimmer.fromColors(
        baseColor: isDark ? const Color(0xFF26262B) : Colors.grey.shade300,
        highlightColor: isDark ? const Color(0xFF383842) : Colors.grey.shade100,
        child: Container(
          height: 260,
          decoration: BoxDecoration(
            color: cardCol,
            borderRadius: BorderRadius.circular(20),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                height: 150,
                decoration: BoxDecoration(
                  color: blockCol,
                  borderRadius: const BorderRadius.vertical(top: Radius.circular(20)),
                ),
              ),
              Padding(
                padding: const EdgeInsets.all(12),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Container(height: 16, width: 180, color: blockCol),
                    const SizedBox(height: 8),
                    Row(
                      children: [
                        Container(height: 12, width: 12, decoration: BoxDecoration(color: blockCol, shape: BoxShape.circle)),
                        const SizedBox(width: 6),
                        Container(height: 12, width: 100, color: blockCol),
                      ],
                    ),
                    const SizedBox(height: 8),
                    Row(
                      children: [
                        Container(height: 12, width: 12, color: blockCol),
                        const SizedBox(width: 6),
                        Container(height: 12, width: 60, color: blockCol),
                        const Spacer(),
                        Container(height: 12, width: 12, color: blockCol),
                        const SizedBox(width: 6),
                        Container(height: 12, width: 30, color: blockCol),
                      ],
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class ChefCardShimmer extends StatelessWidget {
  const ChefCardShimmer({super.key});

  @override
  Widget build(BuildContext context) {
    return Shimmer.fromColors(
      baseColor: Colors.grey.shade300,
      highlightColor: Colors.grey.shade100,
      child: Card(
        margin: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Row(
            children: [
              Container(
                width: 60,
                height: 60,
                decoration: BoxDecoration(color: Colors.grey.shade200, shape: BoxShape.circle),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Container(height: 16, width: 120, color: Colors.grey.shade200),
                    const SizedBox(height: 8),
                    Container(height: 12, width: 200, color: Colors.grey.shade200),
                    const SizedBox(height: 8),
                    Row(
                      children: [
                        Container(height: 12, width: 80, color: Colors.grey.shade200),
                        const SizedBox(width: 16),
                        Container(height: 12, width: 80, color: Colors.grey.shade200),
                      ],
                    ),
                  ],
                ),
              ),
              Container(
                width: 80,
                height: 36,
                decoration: BoxDecoration(color: Colors.grey.shade200, borderRadius: BorderRadius.circular(10)),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class ListShimmer extends StatelessWidget {
  final int itemCount;
  final double itemHeight;

  const ListShimmer({
    super.key,
    this.itemCount = 5,
    this.itemHeight = 72,
  });

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return Shimmer.fromColors(
      baseColor: isDark ? const Color(0xFF26262B) : Colors.grey.shade300,
      highlightColor: isDark ? const Color(0xFF383842) : Colors.grey.shade100,
      child: ListView.builder(
        itemCount: itemCount,
        padding: const EdgeInsets.all(16),
        itemBuilder: (context, index) => Container(
          height: itemHeight,
          margin: const EdgeInsets.only(bottom: 12),
          decoration: BoxDecoration(
            color: isDark ? const Color(0xFF1E1E22) : Colors.white,
            borderRadius: BorderRadius.circular(12),
          ),
        ),
      ),
    );
  }
}

class GridShimmer extends StatelessWidget {
  final int itemCount;

  const GridShimmer({super.key, this.itemCount = 6});

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return Shimmer.fromColors(
      baseColor: isDark ? const Color(0xFF26262B) : Colors.grey.shade300,
      highlightColor: isDark ? const Color(0xFF383842) : Colors.grey.shade100,
      child: GridView.builder(
        itemCount: itemCount,
        padding: const EdgeInsets.all(16),
        gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
          crossAxisCount: 2,
          crossAxisSpacing: 12,
          mainAxisSpacing: 12,
          childAspectRatio: 0.75,
        ),
        itemBuilder: (context, index) => Container(
          decoration: BoxDecoration(
            color: isDark ? const Color(0xFF1E1E22) : Colors.white,
            borderRadius: BorderRadius.circular(16),
          ),
        ),
      ),
    );
  }
}

class ProfileShimmer extends StatelessWidget {
  const ProfileShimmer({super.key});

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final cardCol = isDark ? const Color(0xFF1E1E22) : Colors.white;
    return Shimmer.fromColors(
      baseColor: isDark ? const Color(0xFF26262B) : Colors.grey.shade300,
      highlightColor: isDark ? const Color(0xFF383842) : Colors.grey.shade100,
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Column(
          children: [
            const SizedBox(height: 40),
            Container(
              width: 100,
              height: 100,
              decoration: BoxDecoration(color: cardCol, shape: BoxShape.circle),
            ),
            const SizedBox(height: 16),
            Container(height: 20, width: 150, color: cardCol),
            const SizedBox(height: 8),
            Container(height: 14, width: 120, color: cardCol),
            const SizedBox(height: 24),
            ...List.generate(4, (i) => Container(
              height: 56,
              margin: const EdgeInsets.only(bottom: 12),
              decoration: BoxDecoration(color: cardCol, borderRadius: BorderRadius.circular(12)),
            )),
          ],
        ),
      ),
    );
  }
}
