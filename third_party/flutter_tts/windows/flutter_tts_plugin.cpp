#include "include/flutter_tts/flutter_tts_plugin.h"
// This must be included before many other Windows headers.
#include <windows.h>
#include <ppltasks.h>
#include <VersionHelpers.h>
#include <flutter/method_channel.h>
#include <flutter/plugin_registrar_windows.h>
#include <flutter/standard_method_codec.h>
#include <map>
#include <memory>
#include <sstream>

typedef std::unique_ptr<flutter::MethodResult<flutter::EncodableValue>> FlutterResult;
//typedef flutter::MethodResult<flutter::EncodableValue>* PFlutterResult;

std::unique_ptr<flutter::MethodChannel<>> methodChannel;

#if defined(WINAPI_FAMILY) && (WINAPI_FAMILY == WINAPI_FAMILY_DESKTOP_APP)
#include <winrt/Windows.Media.SpeechSynthesis.h>
#include <winrt/Windows.Media.Playback.h>
#include <winrt/Windows.Media.Core.h>
using namespace winrt;
using namespace Windows::Media::SpeechSynthesis;
using namespace Concurrency;
using namespace std::chrono_literals;
#include <winrt/Windows.Foundation.h>
#include <winrt/Windows.Foundation.Collections.h>
namespace {
	class FlutterTtsPlugin : public flutter::Plugin {
	public:
		static void RegisterWithRegistrar(flutter::PluginRegistrarWindows* registrar);
		FlutterTtsPlugin();
		virtual ~FlutterTtsPlugin();
	private:
		// Called when a method is called on this plugin's channel from Dart.
		void HandleMethodCall(
			const flutter::MethodCall<flutter::EncodableValue>& method_call,
			std::unique_ptr<flutter::MethodResult<flutter::EncodableValue>> result);
		void speak(const std::string, FlutterResult);
		void pause();
		void continuePlay();
		void stop();
		void setVolume(const double);
		void setPitch(const double);
		void setRate(const double);
		void getVoices(flutter::EncodableList&);
		void setVoice(const std::string, const std::string, FlutterResult&);
		void getLanguages(flutter::EncodableList&);
		void setLanguage(const std::string, FlutterResult&);
		void addMplayer();
		// PreppSuite patch (#519): vorher ein IAsyncAction, dessen Fehler
		// niemand ansah, und ein Rueckruf auf dem Thread des Players.
		winrt::fire_and_forget asyncSpeak(const std::string);
		static winrt::fire_and_forget playerDone(FlutterTtsPlugin*,
			std::weak_ptr<bool>, winrt::apartment_context, uint32_t, bool);
		void finishSpeak(const bool);
		static VoiceInformation voiceFor(const std::string&);
		bool speaking();
		bool paused();
		// PreppSuite patch: `{ nullptr }` statt einer Aktivierung. Ein
		// projizierter WinRT-Typ aktiviert seine Laufzeitklasse schon hier,
		// und wirft dabei -- vor dem Rumpf des Konstruktors.
		SpeechSynthesizer synth{ nullptr };
		winrt::Windows::Media::Playback::MediaPlayer mPlayer{ nullptr };
		bool ready = false;
		bool isPaused;
		bool isSpeaking;
		bool awaitSpeakCompletion;
		// Die Antwort, auf die Dart noch wartet, oder leer. Nur ueber
		// finishSpeak() beantworten: das leert sie auch.
		FlutterResult speakResult;
		// PreppSuite patch (#519): der wievielte Player spricht. stop() nimmt
		// einen neuen; was noch zum alten gehoert -- ein Text, der gerade
		// erst synthetisiert wird, ein Ende, das unterwegs ist -- erkennt
		// daran, dass es nicht mehr gemeint ist.
		uint32_t playerNumber = 0;
		// Lebt so lange wie das Plugin. Wer spaeter zurueckkommt, sieht am
		// weak_ptr nach, bevor er es anfasst.
		std::shared_ptr<bool> alive = std::make_shared<bool>(true);
	};

	void FlutterTtsPlugin::RegisterWithRegistrar(
		flutter::PluginRegistrarWindows* registrar) {
		methodChannel =
			std::make_unique<flutter::MethodChannel<flutter::EncodableValue>>(
				registrar->messenger(), "flutter_tts",
				&flutter::StandardMethodCodec::GetInstance());
		// PreppSuite patch: der Konstruktor faengt bereits selbst, dies ist
		// die zweite Naht. Was hier durchkaeme, naehme die App mit.
		std::unique_ptr<FlutterTtsPlugin> plugin;
		try {
			plugin = std::make_unique<FlutterTtsPlugin>();
		}
		catch (...) {
			return;
		}

		methodChannel->SetMethodCallHandler(
			[plugin_pointer = plugin.get()](const auto& call, auto result) {
			plugin_pointer->HandleMethodCall(call, std::move(result));
		});
		registrar->AddPlugin(std::move(plugin));
	}

	void FlutterTtsPlugin::addMplayer() {
		mPlayer = winrt::Windows::Media::Playback::MediaPlayer::MediaPlayer();
		// PreppSuite patch (#519). Der Player ruft auf einem eigenen Thread
		// zurueck, und ein Kanal darf nur auf dem des Fensters benutzt
		// werden. Hier sind wir auf dem des Fensters; `window` ist der Weg
		// dorthin zurueck. MediaFailed kommt an Stelle von MediaEnded, etwa
		// ohne Audiogeraet: ohne den bekaeme `speak` nie eine Antwort.
		winrt::apartment_context window;
		std::weak_ptr<bool> owner = alive;
		const uint32_t number = ++playerNumber;
		mPlayer.MediaEnded(
			[this, owner, window, number](Windows::Media::Playback::MediaPlayer const&,
				Windows::Foundation::IInspectable const&)
			{
				playerDone(this, owner, window, number, true);
			});
		mPlayer.MediaFailed(
			[this, owner, window, number](Windows::Media::Playback::MediaPlayer const&,
				Windows::Media::Playback::MediaPlayerFailedEventArgs const&)
			{
				playerDone(this, owner, window, number, false);
			});
	}

	// PreppSuite patch (#519). Statisch, mit allem als Kopie: bis der Thread
	// des Fensters erreicht ist, kann es das Plugin nicht mehr geben.
	winrt::fire_and_forget FlutterTtsPlugin::playerDone(FlutterTtsPlugin* plugin,
		std::weak_ptr<bool> owner, winrt::apartment_context window,
		uint32_t number, bool said) {
		try {
			// Zuerst weg vom Thread des Players: der naechste Schritt wartet
			// auf das Fenster, und das kann gerade selbst in Close() auf den
			// Player warten.
			co_await winrt::resume_background();
			co_await window;
		}
		catch (...) {
			// Das Fenster gibt es nicht mehr. Dies ist der falsche Thread.
			co_return;
		}
		if (owner.expired() || number != plugin->playerNumber) co_return;
		if (said) methodChannel->InvokeMethod("speak.onComplete", NULL);
		else methodChannel->InvokeMethod("speak.onError",
			std::make_unique<flutter::EncodableValue>("playback failed"));
		plugin->finishSpeak(said);
	}

	// PreppSuite patch (#519): beantwortet das wartende `speak`, genau einmal.
	void FlutterTtsPlugin::finishSpeak(const bool said) {
		isSpeaking = false;
		FlutterResult waiting = std::move(speakResult);
		if (waiting) waiting->Success(flutter::EncodableValue(said ? 1 : 0));
	}

	bool FlutterTtsPlugin::speaking() {
		return isSpeaking;
	}

	bool FlutterTtsPlugin::paused() {
		return isPaused;
	}

	winrt::fire_and_forget FlutterTtsPlugin::asyncSpeak(const std::string text) {
		std::weak_ptr<bool> owner = alive;
		const uint32_t number = playerNumber;
		const DWORD windowThread = GetCurrentThreadId();
		try {
			SpeechSynthesisStream speechStream{
			  co_await synth.SynthesizeTextToStreamAsync(to_hstring(text))
			};
			// PreppSuite patch (#519): inzwischen gestoppt, oder das Fenster
			// ist zu. Ohne diese Zeile sprach die App nach dem Stopp los.
			if (owner.expired() || number != playerNumber) co_return;
			winrt::param::hstring cType = L"Audio";
			winrt::Windows::Media::Core::MediaSource source =
				winrt::Windows::Media::Core::MediaSource::CreateFromStream(speechStream, cType);
			mPlayer.Source(source);
			mPlayer.Play();
			co_return;
		}
		catch (...) {
			// Beantwortet wird unten.
		}
		// PreppSuite patch (#519). Der Fehler blieb bisher im IAsyncAction
		// liegen, und auf `speak` kam nie eine Antwort. Auf einem fremden
		// Thread landet man hier nur, wenn es den des Fensters nicht mehr
		// gibt; dann ist auch niemand mehr da, der wartet.
		if (GetCurrentThreadId() != windowThread) co_return;
		if (owner.expired() || number != playerNumber) co_return;
		methodChannel->InvokeMethod("speak.onError",
			std::make_unique<flutter::EncodableValue>("synthesis failed"));
		finishSpeak(false);
	}

	void FlutterTtsPlugin::speak(const std::string text, FlutterResult result) {
		isSpeaking = true;
		methodChannel->InvokeMethod("speak.onStart", NULL);
		// PreppSuite patch (#519): vor asyncSpeak, denn das kann sofort
		// scheitern und antwortet dann selbst.
        if (awaitSpeakCompletion) speakResult = std::move(result);
        else result->Success(1);
		asyncSpeak(text);
	};

	void FlutterTtsPlugin::pause() {
		mPlayer.Pause();
		isPaused = true;
		methodChannel->InvokeMethod("speak.onPause", NULL);
	}

	void FlutterTtsPlugin::continuePlay() {
		mPlayer.Play();
		isPaused = false;
		methodChannel->InvokeMethod("speak.onContinue", NULL);
	}

	void FlutterTtsPlugin::stop() {
	    methodChannel->InvokeMethod("speak.onCancel", NULL);
		// PreppSuite patch (#519). Die App ruft stop() vor jedem Vorlesen,
		// also auch, wenn noch nie gesprochen wurde oder schon geantwortet
		// ist: finishSpeak() antwortet nur, wo jemand wartet. Die Nummer
		// zuerst, damit nichts vom alten Player mehr zaehlt.
		playerNumber++;
		isPaused = false;
		finishSpeak(true);
		try {
			mPlayer.Close();
			mPlayer = nullptr;
			addMplayer();
		}
		catch (...) {
			// Kein neuer Player, zum Beispiel weil das Audiogeraet weg ist:
			// ab hier kann das Geraet nicht sprechen, wie nach einem
			// gescheiterten Konstruktor.
			mPlayer = nullptr;
			ready = false;
		}
	}
	void FlutterTtsPlugin::setVolume(const double newVolume) { synth.Options().AudioVolume(newVolume); }

	void FlutterTtsPlugin::setPitch(const double newPitch) { synth.Options().AudioPitch(newPitch); }

	void FlutterTtsPlugin::setRate(const double newRate) {
		// PreppSuite patch (#519): aeltere Windows-10-Fassungen kennen die
		// Einstellung nicht. Dann eben in gewohntem Tempo.
		try { synth.Options().SpeakingRate(newRate + 0.5); }
		catch (...) {}
	}

	// PreppSuite patch (#519): die Stimme fuer `language`, oder leer. Zuerst
	// genau diese Sprache, sonst dieselbe aus einem anderen Land: auf einem
	// oesterreichischen Windows liest die Stimme fuer de-AT auch de-DE.
	// `isLanguageAvailable` und `setLanguage` fragen beide hier, damit der
	// Knopf nichts verspricht, was dann eine englische Stimme vorliest.
	VoiceInformation FlutterTtsPlugin::voiceFor(const std::string& language) {
		const auto lowered = [](std::string tag) {
			for (char& c : tag) {
				if (c >= 'A' && c <= 'Z') c = static_cast<char>(c - 'A' + 'a');
			}
			return tag;
		};
		const auto withoutCountry = [](const std::string& tag) {
			return tag.substr(0, tag.find('-'));
		};
		const std::string wanted = lowered(language);
		VoiceInformation related{ nullptr };
		if (wanted.empty()) return related;
		for (const auto& voice : SpeechSynthesizer::AllVoices()) {
			const std::string spoken = lowered(to_string(voice.Language()));
			if (spoken == wanted) return voice;
			if (!related && withoutCountry(spoken) == withoutCountry(wanted)) {
				related = voice;
			}
		}
		return related;
	}

	void FlutterTtsPlugin::getVoices(flutter::EncodableList& voices) {
		auto synthVoices = synth.AllVoices();
		std::for_each(begin(synthVoices), end(synthVoices), [&voices](const VoiceInformation& voice)
			{
				flutter::EncodableMap voiceInfo;
				voiceInfo[flutter::EncodableValue("locale")] = to_string(voice.Language());
				voiceInfo[flutter::EncodableValue("name")] = to_string(voice.DisplayName());
				//  Convert VoiceGender to string
				std::string gender;
				switch (voice.Gender()) {
					case VoiceGender::Male:
						gender = "male";
						break;
					case VoiceGender::Female:
						gender = "female";
						break;
					default:
						gender = "unknown";
						break;
				}
				voiceInfo[flutter::EncodableValue("gender")] = gender; 
				// Identifier example "HKEY_LOCAL_MACHINE\SOFTWARE\Microsoft\Speech_OneCore\Voices\Tokens\MSTTS_V110_enUS_MarkM"
				voiceInfo[flutter::EncodableValue("identifier")] = to_string(voice.Id());
				voices.push_back(flutter::EncodableMap(voiceInfo));
			});
	}

	void FlutterTtsPlugin::setVoice(const std::string voiceLanguage, const std::string voiceName, FlutterResult& result) {
		bool found = false;
		auto voices = synth.AllVoices();
		VoiceInformation newVoice = synth.Voice();
		std::for_each(begin(voices), end(voices), [&voiceLanguage, &voiceName, &found, &newVoice](const VoiceInformation& voice)
			{
				if (to_string(voice.Language()) == voiceLanguage && to_string(voice.DisplayName()) == voiceName)
				{
					newVoice = voice;
					found = true;
				}
			});
		synth.Voice(newVoice);
		if (found) result->Success(1);
		else result->Success(0);
	}

	void FlutterTtsPlugin::getLanguages(flutter::EncodableList& languages) {
		auto synthVoices = synth.AllVoices();
		std::set<flutter::EncodableValue> languagesSet = {};
		std::for_each(begin(synthVoices), end(synthVoices), [&languagesSet](const VoiceInformation& voice)
			{
				languagesSet.insert(flutter::EncodableValue(to_string(voice.Language())));
			});
		std::for_each(begin(languagesSet), end(languagesSet), [&languages](const flutter::EncodableValue value)
			{
				languages.push_back(value);
			});
	}
	void FlutterTtsPlugin::setLanguage(const std::string voiceLanguage, FlutterResult& result) {
		// PreppSuite patch (#519): `found` galt, sobald es irgendeine Stimme
		// gab, auch ohne eine fuer diese Sprache.
		bool found = false;
		try {
			const VoiceInformation voice = voiceFor(voiceLanguage);
			if (voice) {
				synth.Voice(voice);
				found = true;
			}
		}
		catch (...) {
			found = false;
		}
		if (found) result->Success(1);
		else result->Success(0);
	}


	FlutterTtsPlugin::FlutterTtsPlugin() {
		isPaused = false;
		isSpeaking = false;
		awaitSpeakCompletion = false;
		speakResult = FlutterResult();

		// PreppSuite patch. Dieser Konstruktor laeuft aus RegisterPlugins
		// heraus, und dort faengt niemand: eine winrt::hresult_error beendet
		// den Prozess, bevor ein Fenster entsteht -- ohne Meldung, ohne
		// Absturzbericht. Gemessen an 2.1.0 auf Windows 11; derselbe Baum
		// ohne dieses Plugin startete.
		//
		// Die Aktivierung von SpeechSynthesizer und MediaPlayer kann aus
		// Gruenden scheitern, die mit dieser App nichts zu tun haben: eine
		// N-Ausgabe ohne Media Feature Pack, eine Sitzung ohne Audiogeraet.
		// Das darf die App kosten, was es wert ist -- die Sprachausgabe --
		// und nicht mehr.
		try {
			synth = SpeechSynthesizer();
			addMplayer();
			ready = true;
		}
		catch (...) {
			ready = false;
		}
	}

	FlutterTtsPlugin::~FlutterTtsPlugin() {
		// PreppSuite patch (#519): was noch unterwegs ist, findet niemanden.
		alive.reset();
		// PreppSuite patch: eine leere Projektion hat nichts zu schliessen.
		try { if (mPlayer) { mPlayer.Close(); } }
		catch (...) {}
	}

	void FlutterTtsPlugin::HandleMethodCall(
		const flutter::MethodCall<flutter::EncodableValue>& method_call,
		FlutterResult result) {
		// PreppSuite patch. Ohne Sprachausgabe greift jede Methode unten auf
		// eine leere Projektion zu. Eine Antwort hier statt zwanzig Wachen
		// weiter unten, denn die Antwort ist fuer alle dieselbe -- und auf
		// `isLanguageAvailable` liest die Dart-Seite sie als "dieses Geraet
		// kann nicht sprechen".
		if (!ready) {
			result->Success(0);
			return;
		}
		if (method_call.method_name().compare("getPlatformVersion") == 0) {
			std::ostringstream version_stream;
			version_stream << "Windows UWP";
			result->Success(flutter::EncodableValue(version_stream.str()));
		}
		// PreppSuite patch (#519): fehlte, und die Antwort "NotImplemented"
		// las die Dart-Seite als "dieses Geraet kann nicht sprechen". Als
		// bool, wie auf den anderen Plattformen: eine 1 ist in Dart nicht
		// `true`.
		else if (method_call.method_name().compare("isLanguageAvailable") == 0) {
			bool available = false;
			const flutter::EncodableValue arg = method_call.arguments()[0];
			if (std::holds_alternative<std::string>(arg)) {
				try { available = static_cast<bool>(voiceFor(std::get<std::string>(arg))); }
				catch (...) { available = false; }
			}
			result->Success(flutter::EncodableValue(available));
		}

#else
#include <string>
#include <atlstr.h>
#include <array>
#include <sapi.h>
#pragma warning(disable:4996)
#include <sphelper.h>
#pragma warning(default: 4996)
namespace {

	class FlutterTtsPlugin : public flutter::Plugin {
	public:
		static void RegisterWithRegistrar(flutter::PluginRegistrarWindows* registrar);
		FlutterTtsPlugin();
		virtual ~FlutterTtsPlugin();
	private:
		// Called when a method is called on this plugin's channel from Dart.
		void HandleMethodCall(
			const flutter::MethodCall<flutter::EncodableValue>& method_call,
			std::unique_ptr<flutter::MethodResult<flutter::EncodableValue>> result);

		void speak(const std::string, FlutterResult);
		void pause();
		void continuePlay();
		void stop();
		void setVolume(const double);
		void setPitch(const double);
		void setRate(const double);
		void getVoices(flutter::EncodableList&);
		void setVoice(const std::string, const std::string, FlutterResult&);
		void getLanguages(flutter::EncodableList&);
		void setLanguage(const std::string, FlutterResult&);

		ISpVoice* pVoice;
		bool awaitSpeakCompletion = false;
		bool isPaused;
		double pitch;
		bool speaking();
		bool paused();
		FlutterResult speakResult;
    	HANDLE addWaitHandle;
	};

	void FlutterTtsPlugin::RegisterWithRegistrar(
		flutter::PluginRegistrarWindows* registrar) {
		methodChannel =
			std::make_unique<flutter::MethodChannel<flutter::EncodableValue>>(
				registrar->messenger(), "flutter_tts",
				&flutter::StandardMethodCodec::GetInstance());
		auto plugin = std::make_unique<FlutterTtsPlugin>();
		methodChannel->SetMethodCallHandler(
			[plugin_pointer = plugin.get()](const auto& call, auto result) {
			plugin_pointer->HandleMethodCall(call, std::move(result));
		});

		registrar->AddPlugin(std::move(plugin));
	}

	FlutterTtsPlugin::FlutterTtsPlugin() {
		addWaitHandle = NULL;
		isPaused = false;
		speakResult = NULL;
		pVoice = NULL;
		HRESULT hr;
		hr = CoInitializeEx(NULL, COINIT_APARTMENTTHREADED);
		if (FAILED(hr))
		{
			throw std::exception("TTS init failed");
		}

		hr = CoCreateInstance(CLSID_SpVoice, NULL, CLSCTX_ALL, IID_ISpVoice, (void**)&pVoice);
		if (FAILED(hr))
		{
			throw std::exception("TTS create instance failed");
		}
		pitch = 0;
	}

	FlutterTtsPlugin::~FlutterTtsPlugin() {
		::CoUninitialize();
	}

    void CALLBACK setResult(PVOID lpParam, BOOLEAN TimerOrWaitFired)
    {
        flutter::MethodResult<flutter::EncodableValue>* p = (flutter::MethodResult<flutter::EncodableValue>*) lpParam;
        p->Success(1);
    }

    void CALLBACK onCompletion(PVOID lpParam, BOOLEAN TimerOrWaitFired)
    {
        methodChannel->InvokeMethod("speak.onComplete", NULL);
    }

	bool FlutterTtsPlugin::speaking()
	{
		SPVOICESTATUS status;
		pVoice->GetStatus(&status, NULL);
		if (status.dwRunningState == SPRS_IS_SPEAKING) return true;
		return false;
	}
	bool FlutterTtsPlugin::paused() { return isPaused; }


	void FlutterTtsPlugin::speak(const std::string text, FlutterResult result) {
		HRESULT hr;
		const std::string arg = "<PITCH MIDDLE = '" + std::to_string(int((pitch - 1) * 10 * (1 + (pitch < 1)) )) + "'/>" + text;

		int wchars_num = MultiByteToWideChar(CP_UTF8, 0, arg.c_str(), -1, NULL, 0);
		wchar_t* wstr = new wchar_t[wchars_num];
		MultiByteToWideChar(CP_UTF8, 0, arg.c_str(), -1, wstr, wchars_num);
		hr = pVoice->Speak(wstr, 1, NULL);
		delete[] wstr;
		HANDLE speakCompletionHandle = pVoice->SpeakCompleteEvent();
		methodChannel->InvokeMethod("speak.onStart", NULL);
		RegisterWaitForSingleObject(&addWaitHandle, speakCompletionHandle, (WAITORTIMERCALLBACK)&onCompletion, speakResult.get(), INFINITE, WT_EXECUTEONLYONCE);
		if (awaitSpeakCompletion){
		    speakResult = std::move(result);
		    RegisterWaitForSingleObject(&addWaitHandle, speakCompletionHandle, (WAITORTIMERCALLBACK)&setResult, speakResult.get(), INFINITE, WT_EXECUTEONLYONCE);
		}
		else result->Success(1);
	}
	void FlutterTtsPlugin::pause()
	{
		if (isPaused == false)
		{
			pVoice->Pause();
			isPaused = true;
		}
	    methodChannel->InvokeMethod("speak.onPause", NULL);
	}
	void FlutterTtsPlugin::continuePlay()
	{
		isPaused = false;
		pVoice->Resume();
	    methodChannel->InvokeMethod("speak.onContinue", NULL);
	}
	void FlutterTtsPlugin::stop()
	{
		pVoice->Speak(L"", 2, NULL);
		pVoice->Resume();
		isPaused = false;
	    methodChannel->InvokeMethod("speak.onCancel", NULL);
	}
	void FlutterTtsPlugin::setVolume(const double newVolume)
	{
		const USHORT volume = (short)(100 * newVolume);
		pVoice->SetVolume(volume);
	}
	void FlutterTtsPlugin::setPitch(const double newPitch) {pitch = newPitch;}
	void FlutterTtsPlugin::setRate(const double newRate)
	{
		const long speechRate = (long)((newRate - 0.5) * 15);
		pVoice->SetRate(speechRate);
	}
	void FlutterTtsPlugin::getVoices(flutter::EncodableList& voices) {
		HRESULT hr;
		IEnumSpObjectTokens* cpEnum = NULL;
		hr = SpEnumTokens(SPCAT_VOICES, NULL, NULL, &cpEnum);
		if (FAILED(hr)) return;

 		ULONG ulCount = 0;
		// Get the number of voices.
		hr = cpEnum->GetCount(&ulCount);
		if (FAILED(hr)) return;
		ISpObjectToken* cpVoiceToken = NULL;
		while (ulCount--)
		{
			cpVoiceToken = NULL;
			hr = cpEnum->Next(1, &cpVoiceToken, NULL);
			if (FAILED(hr)) return;
			CComPtr<ISpDataKey> cpAttribKey;
			hr = cpVoiceToken->OpenKey(L"Attributes", &cpAttribKey);
			if (FAILED(hr)) return;
			WCHAR* psz = NULL;
			hr = cpAttribKey->GetStringValue(L"Language", &psz);
		    wchar_t locale[25];
            LCIDToLocaleName((LCID)std::strtol(CW2A(psz), NULL, 16), locale, 25, 0);
            ::CoTaskMemFree(psz);
            std::string language = CW2A(locale);
            psz = NULL;
            cpAttribKey->GetStringValue(L"Name", &psz);
			std::string name = CW2A(psz);
			::CoTaskMemFree(psz);
            flutter::EncodableMap voiceInfo;
            voiceInfo[flutter::EncodableValue("locale")] = language;
            voiceInfo[flutter::EncodableValue("name")] = name;
            voices.push_back(flutter::EncodableMap(voiceInfo));
			cpVoiceToken->Release();
		}
	}
	void FlutterTtsPlugin::setVoice(const std::string voiceLanguage, const std::string voiceName, FlutterResult& result) {
		HRESULT hr;
		IEnumSpObjectTokens* cpEnum = NULL;
		hr = SpEnumTokens(SPCAT_VOICES, NULL, NULL, &cpEnum);
		if (FAILED(hr)) { result->Success(0); return; }
		ULONG ulCount = 0;
		hr = cpEnum->GetCount(&ulCount);
		if (FAILED(hr)) { result->Success(0); return; }
		ISpObjectToken* cpVoiceToken = NULL;
		bool success = false;
		while (ulCount--)
		{
			cpVoiceToken = NULL;
			hr = cpEnum->Next(1, &cpVoiceToken, NULL);
			if (FAILED(hr)) { result->Success(0); return; }
			CComPtr<ISpDataKey> cpAttribKey;
			hr = cpVoiceToken->OpenKey(L"Attributes", &cpAttribKey);
			if (FAILED(hr)) { result->Success(0); return; }
			WCHAR* psz = NULL;
			hr = cpAttribKey->GetStringValue(L"Name", &psz);
			if (FAILED(hr)) { result->Success(0); return; }
			std::string name = CW2A(psz);
			::CoTaskMemFree(psz);
			psz = NULL;
			hr = cpAttribKey->GetStringValue(L"Language", &psz);
		    wchar_t locale[25];
            LCIDToLocaleName((LCID)std::strtol(CW2A(psz), NULL, 16), locale, 25, 0);
            ::CoTaskMemFree(psz);
            std::string language = CW2A(locale);
			if (name == voiceName && language == voiceLanguage)
			{
				pVoice->SetVoice(cpVoiceToken);
				success = true;
			}
			cpVoiceToken->Release();
		}
		result->Success(success ? 1 : 0);
	}
	void FlutterTtsPlugin::getLanguages(flutter::EncodableList& languages)
	{
		HRESULT hr;
		IEnumSpObjectTokens* cpEnum = NULL;
		hr = SpEnumTokens(SPCAT_VOICES, NULL, NULL, &cpEnum);
		if (FAILED(hr)) return;

 		ULONG ulCount = 0;
		// Get the number of voices.
		hr = cpEnum->GetCount(&ulCount);
		if (FAILED(hr)) return;
		ISpObjectToken* cpVoiceToken = NULL;
        std::set<flutter::EncodableValue> languagesSet = {};
		while (ulCount--)
		{
			cpVoiceToken = NULL;
			hr = cpEnum->Next(1, &cpVoiceToken, NULL);
			if (FAILED(hr)) return;
			CComPtr<ISpDataKey> cpAttribKey;
			hr = cpVoiceToken->OpenKey(L"Attributes", &cpAttribKey);
			if (FAILED(hr)) return;

			WCHAR* psz = NULL;
			hr = cpAttribKey->GetStringValue(L"Language", &psz);
		    wchar_t locale[25];
            LCIDToLocaleName((LCID)std::strtol(CW2A(psz), NULL, 16), locale, 25, 0);
            std::string language = CW2A(locale);
			languagesSet.insert(flutter::EncodableValue(language));
			::CoTaskMemFree(psz);
			cpVoiceToken->Release();
		}
        std::for_each(begin(languagesSet), end(languagesSet), [&languages](const flutter::EncodableValue value)
            {
                languages.push_back(value);
            });
	}

	void FlutterTtsPlugin::setLanguage(const std::string voiceLanguage, FlutterResult& result) {
		HRESULT hr;
		IEnumSpObjectTokens* cpEnum = NULL;
		hr = SpEnumTokens(SPCAT_VOICES, NULL, NULL, &cpEnum);
		if (FAILED(hr)) { result->Success(0); return; }
		ULONG ulCount = 0;
		hr = cpEnum->GetCount(&ulCount);
		if (FAILED(hr)) { result->Success(0); return; }
		ISpObjectToken* cpVoiceToken = NULL;
		bool found = false;
		while (ulCount--)
		{
			cpVoiceToken = NULL;
			hr = cpEnum->Next(1, &cpVoiceToken, NULL);
			if (FAILED(hr)) { result->Success(0); return; }
			CComPtr<ISpDataKey> cpAttribKey;
			hr = cpVoiceToken->OpenKey(L"Attributes", &cpAttribKey);
			if (FAILED(hr)) { result->Success(0); return; }

			WCHAR* psz = NULL;
			hr = cpAttribKey->GetStringValue(L"Language", &psz);
		    wchar_t locale[25];
            LCIDToLocaleName((LCID)std::strtol(CW2A(psz), NULL, 16), locale, 25, 0);
            std::string language = CW2A(locale);
			if (language == voiceLanguage)
			{
				pVoice->SetVoice(cpVoiceToken);
				found = true;
			}
			::CoTaskMemFree(psz);
			cpVoiceToken->Release();
		}
		if (found) result->Success(1);
		else result->Success(0);
	}


	void FlutterTtsPlugin::HandleMethodCall(
		const flutter::MethodCall<flutter::EncodableValue>& method_call,
		FlutterResult result) {

		if (method_call.method_name().compare("getPlatformVersion") == 0) {
			std::ostringstream version_stream;
			version_stream << "Windows ";
			if (IsWindows10OrGreater()) {
				version_stream << "10+";
			}
			else if (IsWindows8OrGreater()) {
				version_stream << "8";
			}
			else if (IsWindows7OrGreater()) {
				version_stream << "7";
			}
			result->Success(flutter::EncodableValue(version_stream.str()));
		}
#endif
		else if (method_call.method_name().compare("awaitSpeakCompletion") == 0) {
            const flutter::EncodableValue arg = method_call.arguments()[0];
            if (std::holds_alternative<bool>(arg)) {
                awaitSpeakCompletion = std::get<bool>(arg);
                result->Success(1);
            }
            else result->Success(0);
        }
		else if (method_call.method_name().compare("speak") == 0) {
			if (isPaused) { continuePlay(); result->Success(1); return; }
			const flutter::EncodableValue arg = method_call.arguments()[0];
			if (std::holds_alternative<std::string>(arg)) {
				if (!speaking()) {
					const std::string text = std::get<std::string>(arg);
					speak(text, std::move(result));
				}
				else result->Success(0);
			}
			else result->Success(0);
		}
		else if (method_call.method_name().compare("pause") == 0) {
			FlutterTtsPlugin::pause();
			result->Success(1);
		}
		else if (method_call.method_name().compare("setLanguage") == 0) {
			const flutter::EncodableValue arg = method_call.arguments()[0];
			if (std::holds_alternative<std::string>(arg)) {
				const std::string lang = std::get<std::string>(arg);
				setLanguage(lang, result);
			}
			else result->Success(0);
		}
		else if (method_call.method_name().compare("setVolume") == 0) {
			const flutter::EncodableValue arg = method_call.arguments()[0];
			if (std::holds_alternative<double>(arg)) {
				const double newVolume = std::get<double>(arg);
				setVolume(newVolume);
				result->Success(1);
			}
			else result->Success(0);

		}
		else if (method_call.method_name().compare("setSpeechRate") == 0) {
			const flutter::EncodableValue arg = method_call.arguments()[0];
			if (std::holds_alternative<double>(arg)) {
				const double newRate = std::get<double>(arg);
				setRate(newRate);
				result->Success(1);
			}
			else result->Success(0);

		}
        else if (method_call.method_name().compare("setPitch") == 0) {
            const flutter::EncodableValue arg = method_call.arguments()[0];
            if (std::holds_alternative<double>(arg)) {
                const double newPitch = std::get<double>(arg);
                setPitch(newPitch);
                result->Success(1);
            }
            else result->Success(0);
        }
		else if (method_call.method_name().compare("setVoice") == 0) {
			const flutter::EncodableValue arg = method_call.arguments()[0];
			if (std::holds_alternative<flutter::EncodableMap>(arg)) {
				const flutter::EncodableMap voiceInfo = std::get<flutter::EncodableMap>(arg);
				std::string voiceLanguage = "";
				std::string voiceName = "";
				auto voiceLanguage_it = voiceInfo.find(flutter::EncodableValue("locale"));
				if (voiceLanguage_it != voiceInfo.end()) voiceLanguage = std::get<std::string>(voiceLanguage_it->second);
				auto voiceName_it = voiceInfo.find(flutter::EncodableValue("name"));
				if (voiceName_it != voiceInfo.end()) voiceName = std::get<std::string>(voiceName_it->second);
				setVoice(voiceLanguage, voiceName, result);
			}
			else result->Success(0);
		}
		else if (method_call.method_name().compare("stop") == 0) {
			stop();
			result->Success(1);
		}
		else if (method_call.method_name().compare("getLanguages") == 0) {
			flutter::EncodableList l;
			getLanguages(l);
			result->Success(l);
		}
		else if (method_call.method_name().compare("getVoices") == 0) {
			flutter::EncodableList l;
			getVoices(l);
			result->Success(l);
		}
		else {
			result->NotImplemented();
		}
	}
}

void FlutterTtsPluginRegisterWithRegistrar(
	FlutterDesktopPluginRegistrarRef registrar) {
	FlutterTtsPlugin::RegisterWithRegistrar(
		flutter::PluginRegistrarManager::GetInstance()
		->GetRegistrar<flutter::PluginRegistrarWindows>(registrar));
}
