import '../core/services/supabase_service.dart';

class WeddingWorkspaceRepository {
  const WeddingWorkspaceRepository();

  Future<Map<String, dynamic>> admin(String section, {int offset = 0}) async =>
      SupabaseService.client.rpc<Map<String, dynamic>>(
        'wedding_admin_workspace',
        params: {'p_section': section, 'p_offset': offset},
      );

  Future<Map<String, dynamic>> vendor() async => SupabaseService.client
      .rpc<Map<String, dynamic>>('wedding_vendor_workspace');

  Future<void> reviewLegacyReceipt(
    String id, {
    required bool approve,
    required String reason,
  }) async {
    await SupabaseService.client.rpc(
      'wedding_admin_review_legacy_receipt',
      params: {'p_id': id, 'p_approve': approve, 'p_reason': reason},
    );
  }
}
