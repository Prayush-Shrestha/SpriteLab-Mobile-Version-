import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import '../data/pets.dart';
import '../state/app_state.dart';
import '../theme/app_theme.dart';
import '../widgets/pet_sprite_image.dart';

class GalleryScreen extends StatefulWidget {
  final AppState state;
  final VoidCallback onPetSelected;

  const GalleryScreen({
    super.key,
    required this.state,
    required this.onPetSelected,
  });

  @override
  State<GalleryScreen> createState() => _GalleryScreenState();
}

class _GalleryScreenState extends State<GalleryScreen> {
  String _collection = 'all';
  String _category = 'All';
  String _search = '';

  List<PetModel> _filtered() {
    final q = _search.trim().toLowerCase();
    return widget.state.allPets.where((p) {
      if (_collection != 'all' && p.collection != _collection) return false;
      if (_category != 'All' && p.category != _category) return false;
      if (q.isNotEmpty &&
          !p.name.toLowerCase().contains(q) &&
          !p.movement.toLowerCase().contains(q) &&
          !p.category.toLowerCase().contains(q)) {
        return false;
      }
      return true;
    }).toList();
  }

  Future<void> _openUploadDialog() async {
    final nameCtrl = TextEditingController();
    final quoteCtrl = TextEditingController();
    String movement = 'Walker';

    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: AppColors.surface,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
        side: BorderSide(color: AppColors.ink, width: 2),
      ),
      builder: (ctx) {
        return StatefulBuilder(
          builder: (ctx, setSheetState) {
            return Padding(
              padding: EdgeInsets.fromLTRB(
                20,
                18,
                20,
                MediaQuery.of(ctx).viewInsets.bottom + 24,
              ),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    'Upload Your Own Pet',
                    style: TextStyle(
                      fontSize: 19,
                      fontWeight: FontWeight.w900,
                      color: AppColors.ink,
                    ),
                  ),
                  const SizedBox(height: 4),
                  const Text(
                    'Pick any PNG image from your phone gallery to bring it alive!',
                    style: TextStyle(fontSize: 12.5, color: AppColors.inkMuted),
                  ),
                  const SizedBox(height: 14),
                  TextField(
                    controller: nameCtrl,
                    decoration: InputDecoration(
                      labelText: 'Pet Name',
                      hintText: 'e.g. Pixel Pikachu',
                      filled: true,
                      fillColor: AppColors.surfaceTint,
                      border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
                    ),
                  ),
                  const SizedBox(height: 10),
                  DropdownButtonFormField<String>(
                    initialValue: movement,
                    decoration: InputDecoration(
                      labelText: 'Movement Style',
                      filled: true,
                      fillColor: AppColors.surfaceTint,
                      border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
                    ),
                    items: const [
                      DropdownMenuItem(value: 'Walker', child: Text('Walker')),
                      DropdownMenuItem(value: 'Hopper', child: Text('Hopper')),
                      DropdownMenuItem(value: 'Flyer', child: Text('Flyer')),
                      DropdownMenuItem(value: 'Floater', child: Text('Floater')),
                      DropdownMenuItem(value: 'Cruiser', child: Text('Cruiser')),
                    ],
                    onChanged: (v) => setSheetState(() => movement = v ?? 'Walker'),
                  ),
                  const SizedBox(height: 10),
                  TextField(
                    controller: quoteCtrl,
                    decoration: InputDecoration(
                      labelText: 'Greeting Line',
                      hintText: 'Hello! Let\'s have a great day!',
                      filled: true,
                      fillColor: AppColors.surfaceTint,
                      border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
                    ),
                  ),
                  const SizedBox(height: 16),
                  CoralButton(
                    label: 'Choose Image from Gallery →',
                    onPressed: () async {
                      final picker = ImagePicker();
                      final file = await picker.pickImage(source: ImageSource.gallery);
                      if (file == null) return;
                      await widget.state.addCustomPet(
                        name: nameCtrl.text,
                        movement: movement,
                        quote: quoteCtrl.text,
                        sourceImagePath: file.path,
                      );
                      if (ctx.mounted) Navigator.pop(ctx);
                      widget.onPetSelected();
                    },
                  ),
                ],
              ),
            );
          },
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final list = _filtered();
    final activeId = widget.state.activePetId;

    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 8),
          child: Row(
            children: [
              Expanded(
                child: TextField(
                  onChanged: (v) => setState(() => _search = v),
                  style: const TextStyle(fontSize: 13.5, fontWeight: FontWeight.w600),
                  decoration: InputDecoration(
                    hintText: 'Search ${widget.state.allPets.length} pets...',
                    prefixIcon: const Icon(Icons.search_rounded, size: 20),
                    filled: true,
                    fillColor: AppColors.surface,
                    contentPadding: const EdgeInsets.symmetric(vertical: 10),
                    enabledBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(13),
                      borderSide: const BorderSide(color: AppColors.ink, width: 2),
                    ),
                    focusedBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(13),
                      borderSide: const BorderSide(color: AppColors.coral, width: 2),
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 8),
              GestureDetector(
                onTap: _openUploadDialog,
                child: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
                  decoration: BoxDecoration(
                    color: AppColors.butter,
                    borderRadius: BorderRadius.circular(13),
                    border: Border.all(color: AppColors.ink, width: 2),
                    boxShadow: const [BoxShadow(color: AppColors.ink, offset: Offset(0, 2))],
                  ),
                  child: const Text(
                    '+ PNG',
                    style: TextStyle(
                      fontWeight: FontWeight.w900,
                      fontSize: 12.5,
                      color: AppColors.ink,
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),

        // Collection Tabs
        SizedBox(
          height: 36,
          child: ListView(
            scrollDirection: Axis.horizontal,
            padding: const EdgeInsets.symmetric(horizontal: 16),
            children: [
              for (final col in [
                ('all', 'All'),
                ('new', 'New Drops'),
                ('blue', 'Blue Core'),
                ('color', 'Color Pop'),
              ])
                Padding(
                  padding: const EdgeInsets.only(right: 8),
                  child: GestureDetector(
                    onTap: () => setState(() => _collection = col.$1),
                    child: Container(
                      padding: const EdgeInsets.symmetric(horizontal: 13, vertical: 7),
                      decoration: BoxDecoration(
                        color: _collection == col.$1 ? AppColors.ink : AppColors.surface,
                        borderRadius: BorderRadius.circular(99),
                        border: Border.all(color: AppColors.ink, width: 1.8),
                      ),
                      child: Text(
                        col.$2,
                        style: TextStyle(
                          color: _collection == col.$1 ? Colors.white : AppColors.ink,
                          fontWeight: FontWeight.w800,
                          fontSize: 12,
                        ),
                      ),
                    ),
                  ),
                ),
            ],
          ),
        ),
        const SizedBox(height: 8),

        // Category Chips
        SizedBox(
          height: 30,
          child: ListView(
            scrollDirection: Axis.horizontal,
            padding: const EdgeInsets.symmetric(horizontal: 16),
            children: [
              for (final cat in categories)
                Padding(
                  padding: const EdgeInsets.only(right: 6),
                  child: GestureDetector(
                    onTap: () => setState(() => _category = cat),
                    child: Container(
                      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                      decoration: BoxDecoration(
                        color: _category == cat ? AppColors.coralSoft : AppColors.surfaceTint,
                        borderRadius: BorderRadius.circular(99),
                        border: Border.all(
                          color: _category == cat ? AppColors.coral : AppColors.border,
                          width: 1.5,
                        ),
                      ),
                      child: Text(
                        cat,
                        style: TextStyle(
                          color: _category == cat ? AppColors.coral : AppColors.inkMuted,
                          fontWeight: FontWeight.w800,
                          fontSize: 11,
                        ),
                      ),
                    ),
                  ),
                ),
            ],
          ),
        ),
        const SizedBox(height: 10),

        // Pet Grid
        Expanded(
          child: GridView.builder(
            padding: const EdgeInsets.fromLTRB(16, 4, 16, 24),
            gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
              crossAxisCount: 2,
              mainAxisSpacing: 12,
              crossAxisSpacing: 12,
              childAspectRatio: 0.80,
            ),
            itemCount: list.length,
            itemBuilder: (ctx, idx) {
              final pet = list[idx];
              final isSelected = pet.id == activeId;
              return GestureDetector(
                onTap: () async {
                  await widget.state.selectPet(pet.id);
                  widget.onPetSelected();
                },
                child: InkCard(
                  padding: const EdgeInsets.all(10),
                  color: isSelected ? AppColors.coralSoft : AppColors.surface,
                  borderColor: isSelected ? AppColors.coral : AppColors.ink,
                  shadowOffset: isSelected ? 4 : 2.5,
                  radius: 18,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Expanded(
                        child: Container(
                          width: double.infinity,
                          decoration: BoxDecoration(
                            color: AppColors.surfaceTint,
                            borderRadius: BorderRadius.circular(13),
                            border: Border.all(color: AppColors.border, width: 1.4),
                          ),
                          child: Stack(
                            children: [
                              Center(
                                child: PetSpriteImage(pet: pet, size: 86),
                              ),
                              Positioned(
                                top: 6,
                                left: 6,
                                child: Container(
                                  padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2),
                                  decoration: BoxDecoration(
                                    color: AppColors.surface,
                                    borderRadius: BorderRadius.circular(99),
                                    border: Border.all(color: AppColors.border),
                                  ),
                                  child: Text(
                                    pet.movement,
                                    style: const TextStyle(
                                      fontSize: 9.5,
                                      fontWeight: FontWeight.w800,
                                      color: AppColors.ink,
                                    ),
                                  ),
                                ),
                              ),
                              if (isSelected)
                                Positioned(
                                  bottom: 6,
                                  right: 6,
                                  child: Container(
                                    width: 22,
                                    height: 22,
                                    decoration: BoxDecoration(
                                      color: AppColors.mint,
                                      shape: BoxShape.circle,
                                      border: Border.all(color: AppColors.ink, width: 1.5),
                                    ),
                                    child: const Icon(Icons.check, size: 13, color: Colors.white),
                                  ),
                                ),
                              if (pet.isCustom)
                                Positioned(
                                  top: 4,
                                  right: 4,
                                  child: GestureDetector(
                                    onTap: () => widget.state.deleteCustomPet(pet.id),
                                    child: Container(
                                      padding: const EdgeInsets.all(4),
                                      decoration: BoxDecoration(
                                        color: AppColors.roseSoft,
                                        shape: BoxShape.circle,
                                        border: Border.all(color: AppColors.rose),
                                      ),
                                      child: const Icon(
                                        Icons.delete_outline,
                                        size: 13,
                                        color: AppColors.rose,
                                      ),
                                    ),
                                  ),
                                ),
                            ],
                          ),
                        ),
                      ),
                      const SizedBox(height: 8),
                      Text(
                        pet.name,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          fontWeight: FontWeight.w900,
                          fontSize: 13.5,
                          color: AppColors.ink,
                        ),
                      ),
                      Text(
                        pet.phrases.first,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          fontSize: 10.5,
                          color: AppColors.inkMuted,
                        ),
                      ),
                    ],
                  ),
                ),
              );
            },
          ),
        ),
      ],
    );
  }
}
