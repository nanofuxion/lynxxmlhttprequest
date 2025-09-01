// Copyright 2025 The Lynx Authors. All rights reserved.
// Licensed under the Apache License Version 2.0 that can be found in the
// LICENSE file in the root directory of this source tree.
package com.nanofuxion.lynxxmlhttprequest

import android.content.Context
import android.util.Log
import com.lynx.jsbridge.LynxMethod
import com.lynx.jsbridge.LynxModule
import com.lynx.react.bridge.JavaOnlyArray
import com.lynx.react.bridge.JavaOnlyMap
import com.lynx.tasm.behavior.LynxContext
import okhttp3.Call
import okhttp3.Callback
import okhttp3.MediaType.Companion.toMediaTypeOrNull
import okhttp3.OkHttpClient
import okhttp3.Request
import okhttp3.RequestBody.Companion.toRequestBody
import okhttp3.Response
import org.json.JSONObject
import java.io.IOException
import java.util.concurrent.ConcurrentHashMap

class LynxXMLHttpRequestModule(context: Context) : LynxModule(context) {

    private val client = OkHttpClient()
    private val requests = ConcurrentHashMap<Int, Call>()

    companion object {
        private const val TAG = "LynxXMLHttpRequestModule"
    }

    @LynxMethod
    fun send(id: Int, method: String, url: String, body: String?) {
        Log.d(TAG, "Sending request id: $id, method: $method, url: $url with body: $body")
        val requestBuilder = Request.Builder().url(url)

        val mediaType = "application/json; charset=utf-8".toMediaTypeOrNull()
        val requestBody = body?.toRequestBody(mediaType)

        when (method.uppercase()) {
            "POST" -> requestBuilder.post(requestBody!!)
            "PUT" -> requestBuilder.put(requestBody!!)
            "DELETE" -> requestBuilder.delete(requestBody)
            else -> requestBuilder.get()
        }

        val request = requestBuilder.build()
        val call = client.newCall(request)
        requests[id] = call

        call.enqueue(object : Callback {
            override fun onFailure(call: Call, e: IOException) {
                val errorMessage = e.message ?: "Unknown error"
                Log.e(TAG, "Request failed for id: $id, error: $errorMessage")
                val json = JSONObject().apply {
                    put("id", id)
                    put("message", errorMessage)
                }.toString()
                emitEvent("xmlhttprequest:error", json)
                requests.remove(id)
            }

            override fun onResponse(call: Call, response: Response) {
                val responseBody = response.body?.string() ?: ""
                Log.d(TAG, "Response for id: $id, status: ${response.code}, body: $responseBody")
                val json = JSONObject().apply {
                    put("id", id)
                    put("status", response.code)
                    put("responseText", responseBody)
                }.toString()
                emitEvent("xmlhttprequest:load", json)
                requests.remove(id)
            }
        })
    }

    @LynxMethod
    fun abort(id: Int) {
        Log.d(TAG, "Aborting request id: $id")
        requests[id]?.cancel()
        requests.remove(id)
    }

    private fun emitEvent(eventName: String, jsonData: String) {
        Log.d(TAG, "Emitting event: $eventName with payload: $jsonData")
        val lynxContext = mContext as? LynxContext ?: return
        val eventDetails = JavaOnlyMap().apply {
            putString("payload", jsonData)
        }
        val params = JavaOnlyArray().apply {
            pushMap(eventDetails)
        }
        lynxContext.sendGlobalEvent(eventName, params)
    }
}
