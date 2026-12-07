import 'package:flutter/material.dart';
import '../data/merchant_api_service.dart';
import 'merchant_list_view.dart';
import 'merchant_detail_view.dart';

class MerchantScreen extends StatefulWidget {
  final MerchantApiService? apiService;
  final void Function(List<int> bytes, String fileName)? onExportExcel;
  const MerchantScreen({super.key, this.apiService, this.onExportExcel});

  @override
  State<MerchantScreen> createState() => _MerchantScreenState();
}

class _MerchantScreenState extends State<MerchantScreen> {
  late final MerchantApiService _apiService;
  int? _detailTab;
  String? _selectedMerchantId;

  @override
  void initState() {
    super.initState();
    _apiService = widget.apiService ?? MerchantApiService();
  }

  void _openDetail(int tab, {String? merchantId}) {
    setState(() {
      _detailTab = tab;
      _selectedMerchantId = merchantId;
    });
  }

  @override
  Widget build(BuildContext context) => SingleChildScrollView(
    key: ValueKey(_detailTab == null ? 'merchant-list' : 'merchant-detail'),
    child: _detailTab == null
        ? MerchantListView(
            apiService: _apiService,
            onExportExcel: widget.onExportExcel,
            onOpenDetail: (tab) => _openDetail(tab),
            onOpenMerchantDetail: (merchantId, tab) =>
                _openDetail(tab, merchantId: merchantId),
          )
        : MerchantDetailView(
            merchantId: _selectedMerchantId,
            apiService: _apiService,
            tab: _detailTab!,
            onTabChanged: (tab) => setState(() => _detailTab = tab),
            onBack: () => setState(() {
              _detailTab = null;
              _selectedMerchantId = null;
            }),
          ),
  );
}
