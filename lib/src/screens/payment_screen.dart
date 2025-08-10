import 'dart:async';
import 'dart:convert';
import 'dart:typed_data';
import 'package:flutter/material.dart';
import 'package:http/http.dart';
import 'package:efit/src/services/nets_service.dart';
import 'package:efit/src/models/subscription_tier.dart';
import 'package:efit/src/screens/payment_success_screen.dart';
import 'package:efit/src/screens/payment_failure_screen.dart';
import 'package:efit/src/providers/theme_provider.dart';
import 'package:forui/forui.dart';
import 'package:provider/provider.dart';

class PaymentScreen extends StatefulWidget {
  final SubscriptionTier tier;
  final VoidCallback onPaymentSuccess;

  const PaymentScreen({
    Key? key,
    required this.tier,
    required this.onPaymentSuccess,
  }) : super(key: key);

  @override
  State<PaymentScreen> createState() => _PaymentScreenState();
}

class _PaymentScreenState extends State<PaymentScreen> {
  final NETSService netsService = NETSService.instance;

  Uint8List? qrCode;
  String? txnRetrievalRef;
  String? responseCode;
  String? message;

  int timeLeft = 300; // 5 minutes
  String formattedTime = '';
  bool hasError = false;
  bool isLoading = true;
  String errorMessage = '';

  late Timer _timer;

  // Get payment details based on tier
  double get amount => widget.tier.price;
  String get tierName => widget.tier.displayName;
  String get description => widget.tier.description;

  @override
  void initState() {
    super.initState();
    debugPrint('🎬 Initializing payment for $tierName subscription');
    debugPrint('Amount: \$${amount.toStringAsFixed(2)}');

    _initializePayment();
    _startCountdownTimer();
  }

  @override
  void dispose() {
    _timer.cancel();
    netsService.cancelWebhook();
    super.dispose();
  }

  void _initializePayment() async {
    try {
      await _getQrCode();
    } catch (e) {
      setState(() {
        hasError = true;
        isLoading = false;
        errorMessage = 'Failed to initialize payment: $e';
      });
    }
  }

  void _startCountdownTimer() {
    _timer = Timer.periodic(const Duration(seconds: 1), (timer) {
      if (timeLeft > 0) {
        setState(() {
          timeLeft--;
          formattedTime =
              '${(timeLeft ~/ 60).toString().padLeft(2, '0')}:'
              '${(timeLeft % 60).toString().padLeft(2, '0')}';
        });
      } else {
        debugPrint('Payment timeout reached');
        timer.cancel();
        netsService.cancelWebhook();
        _handleTimeout();
      }
    });
  }

  Future<void> _getQrCode() async {
    try {
      debugPrint('Requesting QR code...');
      Response requestResponse = await netsService.requestAPI(
        amount: amount,
        description: description,
      );

      if (requestResponse.statusCode == 200) {
        var data = requestResponse.body;
        var decodedData = jsonDecode(data);

        if (decodedData['result'] != null &&
            decodedData['result']['data'] != null) {
          setState(() {
            qrCode = base64Decode(decodedData['result']['data']['qr_code']);
            isLoading = false;
            hasError = false;
          });

          txnRetrievalRef = decodedData['result']['data']['txn_retrieval_ref'];
          debugPrint('QR code generated successfully');
          debugPrint('Transaction reference: $txnRetrievalRef');

          _startWebhookListener();
        } else {
          throw Exception('Invalid response structure');
        }
      } else {
        throw Exception('Network error: ${requestResponse.statusCode}');
      }
    } catch (e) {
      debugPrint('Error getting QR code: $e');
      setState(() {
        hasError = true;
        isLoading = false;
        errorMessage = e.toString();
      });
    }
  }

  void _startWebhookListener() async {
    if (txnRetrievalRef == null) return;

    debugPrint('Starting webhook listener for: $txnRetrievalRef');

    try {
      Response requestResponse = await netsService.webhookAPI(txnRetrievalRef!);
      final responseBody = requestResponse.body;

      if (responseBody.contains('data:')) {
        String jsonData = responseBody.split('data:')[1].trim();
        var decodedData = jsonDecode(jsonData);

        setState(() {
          message = decodedData['message'];
          responseCode = decodedData['response_code'];
        });

        debugPrint('Webhook Message: $message');
        debugPrint('Response Code: $responseCode');

        if (responseCode == '00') {
          _handlePaymentSuccess();
        } else if (responseCode != null) {
          _handlePaymentFailure();
        }
      }
    } catch (e) {
      debugPrint('Webhook error: $e');
      if (txnRetrievalRef != null) {
        _queryFinalStatus();
      }
    }
  }

  void _queryFinalStatus() async {
    if (txnRetrievalRef == null) return;

    debugPrint('Querying final payment status...');

    try {
      Response response = await netsService.queryAPI(txnRetrievalRef!);

      if (response.statusCode == 200) {
        var decodedData = jsonDecode(response.body);

        if (decodedData['result'] != null &&
            decodedData['result']['data'] != null) {
          final finalResponseCode =
              decodedData['result']['data']['response_code'];

          if (finalResponseCode == '00') {
            _handlePaymentSuccess();
          } else {
            _handlePaymentFailure();
          }
        }
      }
    } catch (e) {
      debugPrint('Query API error: $e');
      _handlePaymentFailure();
    }
  }

  void _handlePaymentSuccess() {
    debugPrint('🎉 Payment successful! Navigating to success screen...');
    _timer.cancel();

    Navigator.pushReplacement(
      context,
      MaterialPageRoute(
        builder: (context) => PaymentSuccessScreen(
          tier: widget.tier,
          amount: amount,
          onContinue: () {
            widget.onPaymentSuccess();
            Navigator.of(context).pop('success');
          },
        ),
      ),
    );
  }

  void _handlePaymentFailure() {
    debugPrint('❌ Payment failed');
    _timer.cancel();

    Navigator.pushReplacement(
      context,
      MaterialPageRoute(
        builder: (context) => PaymentFailureScreen(
          tier: widget.tier,
          amount: amount,
          errorCode: responseCode,
          onRetry: () {
            Navigator.pushReplacement(
              context,
              MaterialPageRoute(
                builder: (context) => PaymentScreen(
                  tier: widget.tier,
                  onPaymentSuccess: widget.onPaymentSuccess,
                ),
              ),
            );
          },
          onCancel: () {
            Navigator.of(context).pop();
          },
        ),
      ),
    );
  }

  void _handleTimeout() {
    Navigator.pushReplacement(
      context,
      MaterialPageRoute(
        builder: (context) => PaymentFailureScreen(
          tier: widget.tier,
          amount: amount,
          errorCode: 'TIMEOUT',
          isTimeout: true,
          onRetry: () {
            Navigator.pushReplacement(
              context,
              MaterialPageRoute(
                builder: (context) => PaymentScreen(
                  tier: widget.tier,
                  onPaymentSuccess: widget.onPaymentSuccess,
                ),
              ),
            );
          },
          onCancel: () {
            Navigator.of(context).pop();
          },
        ),
      ),
    );
  }

  void _retryPayment() {
    setState(() {
      isLoading = true;
      hasError = false;
      errorMessage = '';
      qrCode = null;
      responseCode = null;
      message = null;
      timeLeft = 300;
    });

    _timer.cancel();
    _initializePayment();
    _startCountdownTimer();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Provider.of<ThemeProvider>(context).theme;

    return FScaffold(
      childPad: false,
      header: FHeader.nested(
        title: Text(
          'Complete Payment',
          style: theme.typography.xl2.copyWith(fontWeight: FontWeight.w600),
        ),
        prefixes: [
          IconButton(
            icon: Icon(Icons.arrow_back, color: theme.colors.foreground),
            onPressed: () => Navigator.of(context).pop(),
          ),
        ],
      ),
      child: _buildBody(),
    );
  }

  Widget _buildBody() {
    final theme = Provider.of<ThemeProvider>(context).theme;

    if (isLoading) {
      return _buildLoadingWidget(theme);
    }

    if (hasError) {
      return _buildErrorWidget(theme);
    }

    if (qrCode != null) {
      return _buildQRCodeWidget(theme);
    }

    return _buildLoadingWidget(theme);
  }

  Widget _buildLoadingWidget(FThemeData theme) {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Container(
            padding: EdgeInsets.all(20),
            decoration: BoxDecoration(
              color: theme.colors.background,
              shape: BoxShape.circle,
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withOpacity(0.1),
                  blurRadius: 10,
                  offset: Offset(0, 5),
                ),
              ],
            ),
            child: CircularProgressIndicator(
              strokeWidth: 3,
              valueColor: AlwaysStoppedAnimation<Color>(theme.colors.primary),
            ),
          ),
          SizedBox(height: 24),
          Text(
            'Generating Payment QR Code...',
            style: theme.typography.lg.copyWith(
              fontWeight: FontWeight.w600,
              color: theme.colors.foreground,
            ),
          ),
          SizedBox(height: 8),
          Text(
            'Please wait while we prepare your payment',
            style: theme.typography.base.copyWith(
              color: theme.colors.mutedForeground,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildErrorWidget(FThemeData theme) {
    return Padding(
      padding: EdgeInsets.all(24),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Container(
            padding: EdgeInsets.all(20),
            decoration: BoxDecoration(
              color: theme.colors.destructive.withOpacity(0.1),
              shape: BoxShape.circle,
            ),
            child: Icon(
              Icons.error_outline,
              size: 48,
              color: theme.colors.destructive,
            ),
          ),
          SizedBox(height: 24),
          Text(
            'Payment Setup Failed',
            style: theme.typography.xl.copyWith(
              fontWeight: FontWeight.bold,
              color: theme.colors.foreground,
            ),
          ),
          SizedBox(height: 12),
          Text(
            errorMessage.isNotEmpty
                ? errorMessage
                : 'Unable to generate payment QR code',
            textAlign: TextAlign.center,
            style: theme.typography.base.copyWith(
              color: theme.colors.mutedForeground,
            ),
          ),
          SizedBox(height: 32),
          SizedBox(
            width: double.infinity,
            child: ElevatedButton(
              onPressed: _retryPayment,
              style: ElevatedButton.styleFrom(
                backgroundColor: theme.colors.destructive,
                foregroundColor: Colors.white,
                padding: EdgeInsets.symmetric(vertical: 16),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
                elevation: 2,
              ),
              child: Text(
                'Try Again',
                style: theme.typography.base.copyWith(
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildQRCodeWidget(FThemeData theme) {
    return ListView(
      padding: EdgeInsets.all(16),
      children: [
        // Payment info card - matches your card style
        Container(
          width: double.infinity,
          padding: EdgeInsets.all(20),
          decoration: BoxDecoration(
            color: theme.colors.background,
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: theme.colors.border.withOpacity(0.5)),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withOpacity(0.04),
                blurRadius: 8,
                offset: Offset(0, 2),
              ),
            ],
          ),
          child: Column(
            children: [
              Container(
                padding: EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: theme.colors.primary.withOpacity(0.1),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Icon(
                  Icons.payment,
                  color: theme.colors.primary,
                  size: 32,
                ),
              ),
              SizedBox(height: 16),
              Text(
                '$tierName Subscription',
                style: theme.typography.lg.copyWith(
                  fontWeight: FontWeight.w600,
                  color: theme.colors.foreground,
                ),
              ),
              SizedBox(height: 4),
              Text(
                '\$${amount.toStringAsFixed(2)}',
                style: theme.typography.xl2.copyWith(
                  fontWeight: FontWeight.bold,
                  color: theme.colors.primary,
                ),
              ),
            ],
          ),
        ),

        SizedBox(height: 24),

        // QR Code container - matches your card style
        Container(
          width: double.infinity,
          padding: EdgeInsets.all(24),
          decoration: BoxDecoration(
            color: theme.colors.background,
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: theme.colors.border.withOpacity(0.5)),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withOpacity(0.04),
                blurRadius: 8,
                offset: Offset(0, 2),
              ),
            ],
          ),
          child: Column(
            children: [
              Text(
                'NETS QR Payment',
                style: theme.typography.lg.copyWith(
                  fontWeight: FontWeight.bold,
                  color: theme.colors.foreground,
                ),
              ),
              SizedBox(height: 20),

              // QR Code
              Container(
                padding: EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: theme.colors.muted.withOpacity(0.3),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Image.memory(
                  qrCode!,
                  width: 200,
                  height: 200,
                  fit: BoxFit.contain,
                ),
              ),

              SizedBox(height: 20),

              // Timer
              Container(
                padding: EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                decoration: BoxDecoration(
                  color: timeLeft > 60
                      ? theme.colors.primary
                      : theme.colors.destructive,
                  borderRadius: BorderRadius.circular(20),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(Icons.timer, color: Colors.white, size: 16),
                    SizedBox(width: 6),
                    Text(
                      formattedTime,
                      style: theme.typography.base.copyWith(
                        color: Colors.white,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),

        SizedBox(height: 24),

        // Instructions card - matches your card style
        Container(
          width: double.infinity,
          padding: EdgeInsets.all(20),
          decoration: BoxDecoration(
            color: theme.colors.primary.withOpacity(0.1),
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: theme.colors.primary.withOpacity(0.2)),
          ),
          child: Column(
            children: [
              Icon(
                Icons.qr_code_scanner,
                size: 40,
                color: theme.colors.primary,
              ),
              SizedBox(height: 12),
              Text(
                'How to Pay',
                style: theme.typography.base.copyWith(
                  fontWeight: FontWeight.bold,
                  color: theme.colors.foreground,
                ),
              ),
              SizedBox(height: 12),
              Text(
                '1. Open your NETS mobile app\n'
                '2. Tap "Scan & Pay" or "QR Payment"\n'
                '3. Scan the QR code above\n'
                '4. Confirm the payment amount',
                style: theme.typography.sm.copyWith(
                  color: theme.colors.mutedForeground,
                  height: 1.5,
                ),
              ),
            ],
          ),
        ),

        SizedBox(height: 24),

        // Cancel button
        SizedBox(
          width: double.infinity,
          child: TextButton(
            onPressed: () => Navigator.of(context).pop(),
            style: TextButton.styleFrom(
              padding: EdgeInsets.symmetric(vertical: 16),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(12),
                side: BorderSide(color: theme.colors.border),
              ),
            ),
            child: Text(
              'Cancel Payment',
              style: theme.typography.base.copyWith(
                color: theme.colors.mutedForeground,
              ),
            ),
          ),
        ),
      ],
    );
  }
}
