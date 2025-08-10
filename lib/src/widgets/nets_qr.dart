import 'dart:async';
import 'dart:convert';
import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:http/http.dart';
import 'package:efit/src/services/nets_service.dart';

class NETSQR extends StatefulWidget {
  final VoidCallback onPaymentSuccess;
  final double? amount; // Subscription amount (2.99 or 26.99)
  final String? description; // Subscription description
  final String? tierName; // "Monthly" or "Yearly"

  NETSQR(
    this.onPaymentSuccess, {
    Key? key,
    this.amount,
    this.description,
    this.tierName,
  }) : super(key: key);

  @override
  State<NETSQR> createState() => _NETSQRState();
}

class _NETSQRState extends State<NETSQR> {
  // Use singleton instance instead of GetIt
  final NETSService netsService = NETSService.instance;

  Uint8List? qrCode;
  String? txnRetrievalRef;
  String? responseCode;
  String? message;

  int? timeLeft = 300; // 5 minutes
  String formattedTime = '';
  bool hasError = false;
  String errorMessage = '';

  late Timer _timer;

  @override
  void initState() {
    super.initState();

    getQrCode(); // Initialize QR code and start webhook

    // Start countdown timer for QR code validity
    _timer = Timer.periodic(const Duration(seconds: 1), (timer) {
      if (timeLeft! > 0) {
        setState(() {
          timeLeft = timeLeft! - 1;
          formattedTime =
              '${(timeLeft! ~/ 60).toString().padLeft(2, '0')}:${(timeLeft! % 60).toString().padLeft(2, '0')}';
        });
      } else {
        debugPrint('Payment timeout reached');
        timer.cancel(); // Stop the timer when it reaches zero
        netsService.cancelWebhook(); // Cancel webhook if time runs out
        if (txnRetrievalRef != null) {
          queryAPI(txnRetrievalRef!); // Check final transaction status
        }
      }
    });
  }

  @override
  void dispose() {
    super.dispose();
    _timer.cancel(); // Cancel the timer when widget is disposed
    netsService.cancelWebhook(); // Cancel webhook when widget is disposed
  }

  // Requests the QR code from the NETS service and decodes it for display.
  // Initiates the webhook listener for the transaction.
  void getQrCode() async {
    try {
      debugPrint('Requesting QR code...');
      Response requestResponse = await netsService.requestAPI(
        amount: widget.amount,
        description: widget.description,
      );

      if (requestResponse.statusCode == 200) {
        var data = requestResponse.body;
        var decodedData = jsonDecode(data);

        debugPrint('QR Request Response: $decodedData');

        // Check if the response has the expected structure
        if (decodedData['result'] != null &&
            decodedData['result']['data'] != null) {
          setState(() {
            qrCode = base64Decode(decodedData['result']['data']['qr_code']);
            hasError = false;
          });
          txnRetrievalRef = decodedData['result']['data']['txn_retrieval_ref'];

          debugPrint('QR code generated successfully');
          debugPrint('Transaction reference: $txnRetrievalRef');

          getWebHookAPI(txnRetrievalRef);
        } else {
          debugPrint('Unexpected response structure');
          setState(() {
            hasError = true;
            errorMessage = 'Failed to generate QR code';
          });
        }
      } else {
        debugPrint('QR request failed: ${requestResponse.statusCode}');
        setState(() {
          hasError = true;
          errorMessage = 'Network error: ${requestResponse.statusCode}';
        });
      }
    } catch (e) {
      debugPrint('Error getting QR code: $e');
      setState(() {
        hasError = true;
        errorMessage = 'Error: ${e.toString()}';
      });
    }
  }

  // Listens for updates on the QR transaction using webhook,
  // Extracts message and response code from the stream.
  void getWebHookAPI(txnRetrievalRef) async {
    debugPrint('Starting webhook listener for: $txnRetrievalRef');

    try {
      Response requestResponse = await netsService.webhookAPI(txnRetrievalRef);
      final responseBody = requestResponse.body;

      debugPrint('Webhook response: $responseBody');

      if (responseBody.contains('data:')) {
        String jsonData = responseBody.split('data:')[1].trim();
        debugPrint('Processing webhook data: $jsonData');

        var decodedData = jsonDecode(jsonData);

        setState(() {
          message = decodedData['message'];
          responseCode = decodedData['response_code'];
        });

        debugPrint('Webhook Message: $message');
        debugPrint('Response Code: $responseCode');

        // Check if payment was successful
        if (responseCode == '00') {
          debugPrint('Payment successful! Activating subscription...');
          _timer.cancel(); // Stop countdown

          // Trigger subscription activation after a short delay to show success
          Future.delayed(Duration(seconds: 2), () {
            if (mounted) {
              widget.onPaymentSuccess();
            }
          });
        }
      } else {
        debugPrint('No webhook data received');
      }
    } catch (e) {
      debugPrint('Webhook error: $e');
      // Fallback to query API
      if (txnRetrievalRef != null) {
        queryAPI(txnRetrievalRef);
      }
    }
  }

  // Makes a final query to the NETS API to get the transaction status
  void queryAPI(String txnRetrievalRef) async {
    debugPrint('Querying final payment status...');

    try {
      Response requestResponse = await netsService.queryAPI(txnRetrievalRef);

      if (requestResponse.statusCode == 200) {
        var data = requestResponse.body;
        var decodedData = jsonDecode(data);

        debugPrint('Query response: $decodedData');

        if (decodedData['result'] != null &&
            decodedData['result']['data'] != null) {
          setState(() {
            responseCode = decodedData['result']['data']['response_code'];
          });

          debugPrint('Final response code: $responseCode');

          if (responseCode == '00') {
            debugPrint(
              'Payment confirmed via query! Activating subscription...',
            );
            widget.onPaymentSuccess();
          }
        }
      }
    } catch (e) {
      debugPrint('Query API error: $e');
    }
  }

  // Builds the QR code widget along with timer and payment info
  Widget displayQRCode() {
    return Column(
      children: [
        // Payment info header
        Container(
          margin: EdgeInsets.symmetric(horizontal: 20, vertical: 10),
          padding: EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: Colors.blue[50],
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: Colors.blue[200]!),
          ),
          child: Row(
            children: [
              Icon(Icons.info_outline, color: Colors.blue[700]),
              SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      '${widget.tierName ?? "Premium"} Subscription',
                      style: TextStyle(
                        color: Colors.blue[700],
                        fontWeight: FontWeight.bold,
                        fontSize: 16,
                      ),
                    ),
                    Text(
                      'Amount: \$${(widget.amount ?? 2.00).toStringAsFixed(2)}',
                      style: TextStyle(color: Colors.blue[600], fontSize: 14),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),

        // QR Code
        Container(
          margin: EdgeInsets.symmetric(horizontal: 20),
          padding: EdgeInsets.all(20),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(16),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withOpacity(0.1),
                blurRadius: 10,
                offset: Offset(0, 5),
              ),
            ],
          ),
          child: Column(
            children: [
              Text(
                'NETS Online QR',
                style: TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.bold,
                  color: Colors.black87,
                ),
              ),
              SizedBox(height: 16),
              Image.memory(qrCode!, width: 200, height: 200),
              SizedBox(height: 16),

              // Timer (only show if payment not completed)
              if (responseCode != '00')
                Container(
                  padding: EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                  decoration: BoxDecoration(
                    color: Colors.red,
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Text(
                    formattedTime,
                    style: TextStyle(
                      color: Colors.white,
                      fontWeight: FontWeight.bold,
                      fontSize: 16,
                    ),
                  ),
                ),
            ],
          ),
        ),

        SizedBox(height: 20),

        // Instructions
        Container(
          margin: EdgeInsets.symmetric(horizontal: 20),
          padding: EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: Colors.green[50],
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: Colors.green[200]!),
          ),
          child: Column(
            children: [
              Icon(Icons.qr_code_scanner, size: 32, color: Colors.green[700]),
              SizedBox(height: 8),
              Text(
                'Scan with NETS mobile app to complete payment',
                textAlign: TextAlign.center,
                style: TextStyle(
                  color: Colors.green[700],
                  fontWeight: FontWeight.w500,
                ),
              ),
            ],
          ),
        ),

        SizedBox(height: 10),
      ],
    );
  }

  // Success widget
  Widget buildSuccessWidget() {
    return Container(
      padding: EdgeInsets.all(40),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Container(
            width: 100,
            height: 100,
            decoration: BoxDecoration(
              color: Colors.green,
              shape: BoxShape.circle,
            ),
            child: Icon(Icons.check, color: Colors.white, size: 60),
          ),
          SizedBox(height: 24),
          Text(
            'Payment Successful!',
            style: TextStyle(
              fontSize: 24,
              fontWeight: FontWeight.bold,
              color: Colors.green[700],
            ),
          ),
          SizedBox(height: 12),
          Text(
            '${widget.tierName ?? "Premium"} subscription activated!',
            style: TextStyle(fontSize: 18, color: Colors.green[600]),
          ),
          SizedBox(height: 8),
          Text(
            'Redirecting you back...',
            style: TextStyle(fontSize: 14, color: Colors.grey[600]),
          ),
        ],
      ),
    );
  }

  // Error widget
  Widget buildErrorWidget() {
    return Container(
      padding: EdgeInsets.all(40),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Container(
            width: 100,
            height: 100,
            decoration: BoxDecoration(
              color: Colors.red,
              shape: BoxShape.circle,
            ),
            child: Icon(Icons.error, color: Colors.white, size: 60),
          ),
          SizedBox(height: 24),
          Text(
            'Payment Failed',
            style: TextStyle(
              fontSize: 24,
              fontWeight: FontWeight.bold,
              color: Colors.red[700],
            ),
          ),
          SizedBox(height: 12),
          Text(
            errorMessage.isNotEmpty ? errorMessage : 'Please try again',
            textAlign: TextAlign.center,
            style: TextStyle(fontSize: 16, color: Colors.red[600]),
          ),
          SizedBox(height: 24),
          ElevatedButton(
            onPressed: () {
              setState(() {
                hasError = false;
                errorMessage = '';
                qrCode = null;
                responseCode = null;
                message = null;
                timeLeft = 300;
              });
              getQrCode();
            },
            child: Text('Try Again'),
            style: ElevatedButton.styleFrom(
              backgroundColor: Colors.red[600],
              foregroundColor: Colors.white,
              padding: EdgeInsets.symmetric(horizontal: 32, vertical: 12),
            ),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    // Show error state
    if (hasError) {
      return buildErrorWidget();
    }

    // Show loading while generating QR
    if (qrCode == null) {
      return Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            CircularProgressIndicator(),
            SizedBox(height: 16),
            Text('Generating QR code...'),
            Text('Amount: \$${(widget.amount ?? 2.00).toStringAsFixed(2)}'),
          ],
        ),
      );
    }

    // Show success state
    if (message == 'QR code scanned' && responseCode == '00') {
      return buildSuccessWidget();
    }

    // Show QR code for scanning
    if (timeLeft! > 0 && responseCode == null) {
      return SingleChildScrollView(child: displayQRCode());
    }

    // Show timeout or failure state
    if (timeLeft == 0 || (responseCode != null && responseCode != '00')) {
      return Container(
        padding: EdgeInsets.all(40),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Container(
              width: 100,
              height: 100,
              decoration: BoxDecoration(
                color: Colors.orange,
                shape: BoxShape.circle,
              ),
              child: Icon(Icons.schedule, color: Colors.white, size: 60),
            ),
            SizedBox(height: 24),
            Text(
              timeLeft == 0 ? 'Payment Timeout' : 'Payment Failed',
              style: TextStyle(
                fontSize: 24,
                fontWeight: FontWeight.bold,
                color: Colors.orange[700],
              ),
            ),
            SizedBox(height: 12),
            Text(
              timeLeft == 0
                  ? 'The payment session has expired. Please try again.'
                  : 'Payment failed with code: $responseCode',
              textAlign: TextAlign.center,
              style: TextStyle(fontSize: 16, color: Colors.orange[600]),
            ),
            SizedBox(height: 24),
            ElevatedButton(
              onPressed: () {
                setState(() {
                  qrCode = null;
                  responseCode = null;
                  message = null;
                  timeLeft = 300;
                  hasError = false;
                  errorMessage = '';
                });
                getQrCode();
              },
              child: Text('Try Again'),
              style: ElevatedButton.styleFrom(
                backgroundColor: Colors.orange[600],
                foregroundColor: Colors.white,
                padding: EdgeInsets.symmetric(horizontal: 32, vertical: 12),
              ),
            ),
          ],
        ),
      );
    }

    // Default fallback
    return Center(child: CircularProgressIndicator());
  }
}
