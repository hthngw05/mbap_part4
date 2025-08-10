import 'dart:async';
import 'dart:convert';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:http/http.dart';

class NETSService {
  final String apiKey = 'tGxlyBwbpIaVYvUxb8UX';
  final String projectId = '3bb17359-419b-4654-bfe7-d2da330f638c';
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;
  // Stream subscription used to listen to Server-Sent Events (SSE)
  StreamSubscription<String>? SSEsubscription;

  static NETSService? _instance;
  static NETSService get instance {
    _instance ??= NETSService._internal();
    return _instance!;
  }

  NETSService._internal(); // Private constructor

  // Cancels the SSE stream if active
  void cancelWebhook() {
    SSEsubscription?.cancel();
    debugPrint('Webhook stream cancelled');
  }

  // Sends a request to generate a NETS QR payment transaction
  // Modified to accept custom amounts for different subscription tiers
  Future<Response> requestAPI({double? amount, String? description}) async {
    final paymentAmount =
        amount ?? 2.99; // Default to $2.99 if no amount specified
    final paymentDescription = description ?? 'eFit Premium Subscription';

    try {
      Uri url = Uri.parse(
        'https://sandbox.nets.openapipaas.com/api/v1/common/payments/nets-qr/request',
      );

      debugPrint(
        'Requesting QR for amount: \$${paymentAmount.toStringAsFixed(2)}',
      );
      debugPrint('Description: $paymentDescription');
      debugPrint('URL: $url');

      final response = await post(
        url,
        body: jsonEncode({
          'txn_id':
              'sandbox_nets|m|8ff8e5b6-d43e-4786-8ac5-7accf8c5bd9b', // Fixed sandbox transaction ID
          'amt_in_dollars':
              paymentAmount, // Dynamic amount based on subscription tier
          'notify_mobile': 0,
        }),
        headers: {
          'Content-Type': 'application/json',
          'api-key': apiKey,
          'project-id': projectId,
        },
      );

      debugPrint('Request API Response: ${response.statusCode}');
      if (response.statusCode != 200) {
        debugPrint('Request API Error: ${response.body}');
      }

      return response;
    } catch (e) {
      // Return a 500 response if an exception occurs
      debugPrint("Request API Exception: $e");
      return Response(
        '{"error": "Error occurred: $e"}',
        500,
        headers: {'Content-Type': 'application/json'},
      );
    }
  }

  // Listens for real-time payment status updates from NETS using SSE
  Future<Response> webhookAPI(String txnRetrievalRef) async {
    final maxRetries = 2;
    var attempt = 0;
    bool success = false;

    debugPrint('Starting webhook for txnRetrievalRef: $txnRetrievalRef');

    while (attempt < maxRetries && !success) {
      debugPrint("Webhook Attempt: ${attempt + 1}");
      try {
        final client = Client();
        final url = Uri.parse(
          'https://sandbox.nets.openapipaas.com/api/v1/common/payments/nets/webhook?txn_retrieval_ref=$txnRetrievalRef',
        );

        final request = Request('GET', url)
          ..headers.addAll({
            'Accept': 'text/event-stream',
            'Connection': 'keep-alive',
            'api-key': apiKey,
            'project-id': projectId,
          });

        final streamedResponse = await client.send(request);

        // If the stream starts successfully
        if (streamedResponse.statusCode == 200) {
          debugPrint('Webhook stream connected successfully');
          final completer = Completer<Response>();
          final buffer = StringBuffer();

          // Listen to the SSE stream
          SSEsubscription = streamedResponse.stream
              .transform(utf8.decoder)
              .listen(
                (chunk) {
                  buffer.write(chunk);
                  debugPrint('Received chunk: $chunk');
                  // Complete the future if 'data:' is received
                  if (buffer.toString().contains('data:')) {
                    debugPrint('Webhook data received');
                    completer.complete(Response(buffer.toString(), 200));
                  }
                },
                onError: (e) {
                  debugPrint("Stream error: $e");
                  completer.completeError(e);
                },
                onDone: () {
                  debugPrint('Webhook stream completed');
                  // Handle completion if stream ends
                  if (!completer.isCompleted) {
                    completer.complete(Response(buffer.toString(), 200));
                  }
                  client.close();
                },
              );

          final response = await completer.future;
          success = true;
          return response;
        } else {
          debugPrint(
            'Webhook connection failed: ${streamedResponse.statusCode}',
          );
        }
      } catch (e) {
        debugPrint("Webhook error: $e");
      } finally {
        attempt++;
        if (attempt < maxRetries) {
          await Future.delayed(Duration(seconds: 2));
        }
      }
    }

    // If all retry attempts fail
    debugPrint('Max webhook retry attempts reached');
    return Response(
      '{"error": "Max retry attempts reached"}',
      500,
      headers: {'Content-Type': 'application/json'},
    );
  }

  // Queries the latest payment status using the transaction retrieval reference
  Future<Response> queryAPI(String txnRetrievalRef) async {
    try {
      Uri url = Uri.parse(
        'https://sandbox.nets.openapipaas.com/api/v1/common/payments/nets-qr/request',
      );

      debugPrint('Querying payment status for: $txnRetrievalRef');

      final response = await post(
        url,
        body: jsonEncode({
          'txn_retrieval_ref': txnRetrievalRef,
          'frontend_timeout_status': 1, // Indicates frontend timeout scenario
        }),
        headers: {
          'Content-Type': 'application/json',
          'api-key': apiKey,
          'project-id': projectId,
        },
      );

      debugPrint('Query API Response: ${response.statusCode}');
      debugPrint('Query Response Body: ${response.body}');
      return response;
    } catch (e) {
      debugPrint("Query API Exception: $e");
      return Response(
        '{"error": "Error occurred: $e"}',
        500,
        headers: {'Content-Type': 'application/json'},
      );
    }
  }

  /// Process successful payment and update user subscription
  Future<void> processSuccessfulPayment(
    String transactionId,
    String userId,
    String planId,
  ) async {
    try {
      debugPrint('Processing successful payment...');
      debugPrint('Transaction ID: $transactionId');
      debugPrint('User ID: $userId');
      debugPrint('Plan ID: $planId');

      // Calculate expiry date based on plan
      DateTime expiryDate;
      String accountTier;

      switch (planId) {
        case 'monthly_premium':
          expiryDate = DateTime.now().add(Duration(days: 30));
          accountTier = 'premium';
          break;
        case 'yearly_premium':
          expiryDate = DateTime.now().add(Duration(days: 365));
          accountTier = 'premium';
          break;
        default:
          throw Exception('Invalid plan ID: $planId');
      }

      debugPrint('Expiry date: $expiryDate');
      debugPrint('Account tier: $accountTier');

      // Update user document in Firestore
      await _firestore.collection('users').doc(userId).update({
        'accountTier': accountTier,
        'premiumExpiresAt': Timestamp.fromDate(expiryDate),
        'subscription': {
          'plan': planId,
          'expiryDate': Timestamp.fromDate(expiryDate),
          'transactionId': transactionId,
          'autoRenew': true,
          'status': 'active',
          'createdAt': FieldValue.serverTimestamp(),
        },
        'updatedAt': FieldValue.serverTimestamp(),
      });

      debugPrint('✅ User document updated successfully');

      // Create payment record for tracking
      await _firestore.collection('payments').add({
        'userId': userId,
        'transactionId': transactionId,
        'planId': planId,
        'amount': _getPlanAmount(planId),
        'currency': 'USD',
        'status': 'completed',
        'createdAt': FieldValue.serverTimestamp(),
      });

      debugPrint('✅ Payment record created successfully');
      debugPrint('🎉 Successfully processed payment for user: $userId');
    } catch (e) {
      debugPrint('❌ Error processing payment: $e');
      rethrow;
    }
  }

  /// Get plan amount based on plan ID
  double _getPlanAmount(String planId) {
    switch (planId) {
      case 'monthly_premium':
        return 2.99;
      case 'yearly_premium':
        return 26.99;
      default:
        return 0.0;
    }
  }
}
