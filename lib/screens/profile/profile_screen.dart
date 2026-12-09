// ignore_for_file: deprecated_member_use, use_build_context_synchronously

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:uuid/uuid.dart';
import '../../constants/app_constants.dart';
import '../../models/models.dart';
import '../../providers/providers.dart';
import '../../widgets/web_navbar.dart';

class ProfileScreen extends ConsumerWidget {
  const ProfileScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final isLoggedIn = ref.watch(authStateProvider).valueOrNull != null;
    if (!isLoggedIn) {
      return Scaffold(
        appBar: const WebNavBar(),
        body: Center(
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              const Text('Please login to view your profile', style: TextStyle(fontSize: 16)),
              const SizedBox(height: 16),
              ElevatedButton(onPressed: () => context.go(AppRoutes.login), child: const Text('Login')),
            ],
          ),
        ),
      );
    }

    final user = ref.watch(currentUserProvider).valueOrNull;
    final w = MediaQuery.of(context).size.width;
    final isMobile = w < 700;

    return Scaffold(
      appBar: const WebNavBar(),
      backgroundColor: AppColors.background,
      body: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 900),
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(24),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text('My Profile', style: TextStyle(fontSize: 22, fontWeight: FontWeight.bold)),
                const SizedBox(height: 20),

                if (user == null)
                  const Center(child: CircularProgressIndicator())
                else ...[
                  // ── Profile card + wallet + loyalty ──────────────────────
                  isMobile
                      ? Column(children: [
                          _ProfileCard(user: user),
                          const SizedBox(height: 12),
                          _WalletCard(user: user),
                          const SizedBox(height: 12),
                          _LoyaltyCard(user: user),
                        ])
                      : Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Expanded(flex: 2, child: _ProfileCard(user: user)),
                            const SizedBox(width: 16),
                            Expanded(child: Column(children: [
                              _WalletCard(user: user),
                              const SizedBox(height: 12),
                              _LoyaltyCard(user: user),
                            ])),
                          ],
                        ),

                  const SizedBox(height: 20),

                  // ── Referral code ─────────────────────────────────────────
                  if (user.referralCode.isNotEmpty) _ReferralCard(code: user.referralCode),

                  const SizedBox(height: 20),

                  // ── Saved Addresses ───────────────────────────────────────
                  _AddressSection(user: user, ref: ref),

                  const SizedBox(height: 20),

                  // ── Quick links ───────────────────────────────────────────
                  _MenuItem(icon: Icons.receipt_long_outlined, label: 'My Orders', onTap: () => context.go(AppRoutes.orders)),
                  _MenuItem(icon: Icons.favorite_border_rounded, label: 'My Wishlist', onTap: () => context.go(AppRoutes.wishlist)),
                  _MenuItem(icon: Icons.local_offer_outlined, label: 'Offers', onTap: () => context.go(AppRoutes.offers)),

                  const SizedBox(height: 20),

                  // ── Logout ────────────────────────────────────────────────
                  SizedBox(
                    width: double.infinity,
                    child: OutlinedButton.icon(
                      onPressed: () async {
                        await ref.read(authServiceProvider).signOut();
                        if (context.mounted) context.go(AppRoutes.home);
                      },
                      icon: const Icon(Icons.logout, color: AppColors.error),
                      label: const Text('Logout', style: TextStyle(color: AppColors.error)),
                      style: OutlinedButton.styleFrom(side: const BorderSide(color: AppColors.error)),
                    ),
                  ),
                  const SizedBox(height: 40),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }
}

// ── Profile Card ──────────────────────────────────────────────────────────────
class _ProfileCard extends StatelessWidget {
  final UserModel user;
  const _ProfileCard({required this.user});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        boxShadow: [BoxShadow(color: Colors.black.withOpacity(0.05), blurRadius: 8)],
      ),
      child: Row(
        children: [
          CircleAvatar(
            radius: 36,
            backgroundColor: AppColors.primarySurface,
            backgroundImage: user.photoUrl != null && user.photoUrl!.isNotEmpty
                ? NetworkImage(user.photoUrl!)
                : null,
            child: user.photoUrl == null || user.photoUrl!.isEmpty
                ? Text(
                    user.name.isNotEmpty ? user.name[0].toUpperCase() : 'U',
                    style: const TextStyle(fontSize: 28, fontWeight: FontWeight.bold, color: AppColors.primary),
                  )
                : null,
          ),
          const SizedBox(width: 16),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(user.name, style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
                if (user.phone.isNotEmpty)
                  Text(user.phone, style: const TextStyle(color: AppColors.textSecondary, fontSize: 13)),
                if (user.email != null && user.email!.isNotEmpty)
                  Text(user.email!, style: const TextStyle(color: AppColors.textSecondary, fontSize: 13)),
                const SizedBox(height: 4),
                Text('${user.totalOrders} orders placed',
                    style: const TextStyle(fontSize: 12, color: AppColors.primary, fontWeight: FontWeight.w600)),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

// ── Wallet Card ───────────────────────────────────────────────────────────────
class _WalletCard extends StatelessWidget {
  final UserModel user;
  const _WalletCard({required this.user});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        gradient: AppColors.primaryGradient,
        borderRadius: BorderRadius.circular(16),
      ),
      child: Row(
        children: [
          const Icon(Icons.account_balance_wallet, color: Colors.white, size: 28),
          const SizedBox(width: 12),
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text('Wallet Balance', style: TextStyle(color: Colors.white70, fontSize: 12)),
              Text('₹${user.walletBalance.toStringAsFixed(2)}',
                  style: const TextStyle(color: Colors.white, fontSize: 20, fontWeight: FontWeight.bold)),
            ],
          ),
        ],
      ),
    );
  }
}

// ── Loyalty Card ──────────────────────────────────────────────────────────────
class _LoyaltyCard extends StatelessWidget {
  final UserModel user;
  const _LoyaltyCard({required this.user});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: const Color(0xFFFFF8E1),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: const Color(0xFFFFB300).withOpacity(0.4)),
      ),
      child: Row(
        children: [
          const Text('⭐', style: TextStyle(fontSize: 24)),
          const SizedBox(width: 12),
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text('Loyalty Points', style: TextStyle(color: Color(0xFF795548), fontSize: 12)),
              Text('${user.loyaltyPoints} pts',
                  style: const TextStyle(color: Color(0xFF5D4037), fontSize: 20, fontWeight: FontWeight.bold)),
            ],
          ),
        ],
      ),
    );
  }
}

// ── Referral Card ─────────────────────────────────────────────────────────────
class _ReferralCard extends StatelessWidget {
  final String code;
  const _ReferralCard({required this.code});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppColors.primary.withOpacity(0.2)),
        boxShadow: [BoxShadow(color: Colors.black.withOpacity(0.04), blurRadius: 6)],
      ),
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.all(10),
            decoration: BoxDecoration(
              color: AppColors.primarySurface,
              borderRadius: BorderRadius.circular(10),
            ),
            child: const Icon(Icons.card_giftcard_rounded, color: AppColors.primary, size: 22),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text('Your Referral Code',
                    style: TextStyle(fontSize: 13, fontWeight: FontWeight.w600, color: AppColors.textPrimary)),
                const SizedBox(height: 4),
                Text(code,
                    style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w800,
                        color: AppColors.primary, letterSpacing: 2)),
                const Text('Share & earn rewards when friends order',
                    style: TextStyle(fontSize: 11, color: AppColors.textSecondary)),
              ],
            ),
          ),
          IconButton(
            onPressed: () {
              Clipboard.setData(ClipboardData(text: code));
              ScaffoldMessenger.of(context).showSnackBar(
                const SnackBar(content: Text('Referral code copied!'), duration: Duration(seconds: 2)),
              );
            },
            icon: const Icon(Icons.copy_rounded, color: AppColors.primary, size: 20),
            tooltip: 'Copy code',
          ),
        ],
      ),
    );
  }
}

// ── Address Section ───────────────────────────────────────────────────────────
class _AddressSection extends ConsumerStatefulWidget {
  final UserModel user;
  final WidgetRef ref;
  const _AddressSection({required this.user, required this.ref});

  @override
  ConsumerState<_AddressSection> createState() => _AddressSectionState();
}

class _AddressSectionState extends ConsumerState<_AddressSection> {
  bool _showForm = false;
  final _nameCtrl = TextEditingController();
  final _phoneCtrl = TextEditingController();
  final _addressCtrl = TextEditingController();
  final _cityCtrl = TextEditingController();
  final _stateCtrl = TextEditingController();
  final _pincodeCtrl = TextEditingController();
  bool _saving = false;

  @override
  void dispose() {
    _nameCtrl.dispose(); _phoneCtrl.dispose(); _addressCtrl.dispose();
    _cityCtrl.dispose(); _stateCtrl.dispose(); _pincodeCtrl.dispose();
    super.dispose();
  }

  Future<void> _saveAddress() async {
    if (_nameCtrl.text.isEmpty || _addressCtrl.text.isEmpty || _cityCtrl.text.isEmpty || _pincodeCtrl.text.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Please fill all required fields')));
      return;
    }
    setState(() => _saving = true);
    try {
      final address = AddressModel(
        id: const Uuid().v4(),
        label: 'Home',
        fullAddress: _addressCtrl.text.trim(),
        city: _cityCtrl.text.trim(),
        state: _stateCtrl.text.trim(),
        pincode: _pincodeCtrl.text.trim(),
        name: _nameCtrl.text.trim(),
        contact: _phoneCtrl.text.trim(),
        latitude: 0, longitude: 0,
        isDefault: widget.user.addresses.isEmpty,
      );
      await ref.read(authServiceProvider).addAddress(widget.user.uid, address);
      setState(() { _showForm = false; });
      _nameCtrl.clear(); _phoneCtrl.clear(); _addressCtrl.clear();
      _cityCtrl.clear(); _stateCtrl.clear(); _pincodeCtrl.clear();
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Address saved!')));
    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Failed: $e')));
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        boxShadow: [BoxShadow(color: Colors.black.withOpacity(0.05), blurRadius: 8)],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const Text('Saved Addresses',
                  style: TextStyle(fontSize: 15, fontWeight: FontWeight.bold)),
              TextButton.icon(
                onPressed: () => setState(() => _showForm = !_showForm),
                icon: Icon(_showForm ? Icons.close : Icons.add, size: 16),
                label: Text(_showForm ? 'Cancel' : 'Add New'),
              ),
            ],
          ),

          if (widget.user.addresses.isEmpty && !_showForm)
            const Padding(
              padding: EdgeInsets.symmetric(vertical: 12),
              child: Text('No saved addresses yet', style: TextStyle(color: AppColors.textSecondary)),
            ),

          ...widget.user.addresses.map((addr) => Container(
            margin: const EdgeInsets.only(top: 10),
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: addr.isDefault ? AppColors.primarySurface : AppColors.surfaceVariant,
              borderRadius: BorderRadius.circular(10),
              border: Border.all(
                color: addr.isDefault ? AppColors.primary.withOpacity(0.3) : Colors.transparent,
              ),
            ),
            child: Row(
              children: [
                Icon(
                  addr.label == 'Work' ? Icons.work_outline : Icons.home_outlined,
                  color: AppColors.primary, size: 18,
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Text(addr.name, style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 13)),
                          if (addr.isDefault) ...[
                            const SizedBox(width: 8),
                            Container(
                              padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                              decoration: BoxDecoration(
                                color: AppColors.primary,
                                borderRadius: BorderRadius.circular(4),
                              ),
                              child: const Text('Default', style: TextStyle(color: Colors.white, fontSize: 9, fontWeight: FontWeight.w700)),
                            ),
                          ],
                        ],
                      ),
                      Text(addr.fullAddress, style: const TextStyle(fontSize: 12, color: AppColors.textSecondary)),
                      Text('${addr.city}, ${addr.pincode}', style: const TextStyle(fontSize: 12, color: AppColors.textSecondary)),
                    ],
                  ),
                ),
                IconButton(
                  onPressed: () async {
                    await ref.read(authServiceProvider).deleteAddress(widget.user.uid, addr.id);
                  },
                  icon: const Icon(Icons.delete_outline, color: AppColors.error, size: 18),
                  tooltip: 'Delete',
                ),
              ],
            ),
          )),

          if (_showForm) ...[
            const SizedBox(height: 16),
            const Divider(),
            const SizedBox(height: 12),
            const Text('New Address', style: TextStyle(fontWeight: FontWeight.w600, fontSize: 13)),
            const SizedBox(height: 12),
            Row(children: [
              Expanded(child: _Field(ctrl: _nameCtrl, label: 'Full Name *')),
              const SizedBox(width: 12),
              Expanded(child: _Field(ctrl: _phoneCtrl, label: 'Phone')),
            ]),
            const SizedBox(height: 10),
            _Field(ctrl: _addressCtrl, label: 'Full Address *', maxLines: 2),
            const SizedBox(height: 10),
            Row(children: [
              Expanded(child: _Field(ctrl: _cityCtrl, label: 'City *')),
              const SizedBox(width: 10),
              Expanded(child: _Field(ctrl: _stateCtrl, label: 'State')),
              const SizedBox(width: 10),
              Expanded(child: _Field(ctrl: _pincodeCtrl, label: 'Pincode *')),
            ]),
            const SizedBox(height: 14),
            SizedBox(
              width: double.infinity,
              child: ElevatedButton(
                onPressed: _saving ? null : _saveAddress,
                child: _saving
                    ? const SizedBox(height: 18, width: 18, child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white))
                    : const Text('Save Address'),
              ),
            ),
          ],
        ],
      ),
    );
  }
}

class _Field extends StatelessWidget {
  final TextEditingController ctrl;
  final String label;
  final int maxLines;
  const _Field({required this.ctrl, required this.label, this.maxLines = 1});

  @override
  Widget build(BuildContext context) {
    return TextField(
      controller: ctrl,
      maxLines: maxLines,
      decoration: InputDecoration(labelText: label, isDense: true),
    );
  }
}

class _MenuItem extends StatelessWidget {
  final IconData icon;
  final String label;
  final VoidCallback onTap;
  const _MenuItem({required this.icon, required this.label, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.only(bottom: 8),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
        boxShadow: [BoxShadow(color: Colors.black.withOpacity(0.04), blurRadius: 4)],
      ),
      child: ListTile(
        leading: Icon(icon, color: AppColors.primary),
        title: Text(label, style: const TextStyle(fontSize: 14)),
        trailing: const Icon(Icons.chevron_right, color: AppColors.textSecondary),
        onTap: onTap,
      ),
    );
  }
}
