import React, { useState, useEffect, useRef } from 'react';
import { X } from 'lucide-react';
import { TopAppBar } from './components/TopAppBar';
import { NavigationDrawer } from './components/NavigationDrawer';
import { BottomNavBar } from './components/BottomNavBar';
import { ReaderView } from './components/ReaderView';
import { SearchView } from './components/SearchView';
import { SavedVersesView } from './components/SavedVersesView';
import { AIMentorView } from './components/AIMentorView';
import { LockscreenWidgetView } from './components/LockscreenWidgetView';
import { BiblicalMapsView } from './components/BiblicalMapsView';
import { HomeView } from './components/HomeView';
import { EventsView } from './components/EventsView';
import { SaveVerseModal } from './components/SaveVerseModal';
import { ShareModal } from './components/ShareModal';
import { QuickSettingsModal } from './components/QuickSettingsModal';
import { FeedbackModal } from './components/FeedbackModal';
import { OfflineDownloadManager } from './components/OfflineDownloadManager';
import { SplashScreen } from './components/SplashScreen';
import { CoachMarkOverlay, COACHMARK_STORAGE_KEY } from './components/CoachMarkOverlay';
import { StorageService } from './services/storageService';
import { ShareContent } from './services/shareService';
import { ActiveTab, BibleVerse, LocalBookmark, ReadingSettings, HighlightColor } from './types';
import { initBibleDatabase, getLocalBooksSync, getBookByIdOrNumber } from './services/bibleDatabaseService';
import { startFullDownload } from './services/offlineBibleService';
import { AuthProvider, useAuth } from './features/auth/context/AuthContext';
import { LoginView } from './features/auth/LoginView';
import { ChurchSelectorView } from './features/church/ChurchSelectorView';
import { ChurchAdminHub, ChurchAdminTab } from './features/admin/ChurchAdminHub';
import { AdminHubLayout, AdminSubTab } from './features/admin/AdminHubLayout';
import { PulpitModeView } from './features/admin/PulpitModeView';

function AppContent() {
  const [showSplash, setShowSplash] = useState(() => {
    try {
      return localStorage.getItem('sanctuary_bible_imported') !== 'true';
    } catch {
      return true;
    }
  });
  const [showCoachMark, setShowCoachMark] = useState(false);
  const [activeTab, setActiveTab] = useState<ActiveTab>('home');
  const [adminSubTab, setAdminSubTab] = useState<AdminSubTab>('memberships');
  const [isDrawerOpenMobile, setIsDrawerOpenMobile] = useState(false);
  const [isQuickSettingsOpen, setIsQuickSettingsOpen] = useState(false);
  const [isFeedbackOpen, setIsFeedbackOpen] = useState(false);
  const [selectedMapItineraryId, setSelectedMapItineraryId] = useState<string | undefined>(undefined);
  const [selectedMapWaypointId, setSelectedMapWaypointId] = useState<string | undefined>(undefined);

  // Global Auth and Tenant Context
  const {
    isLoginModalOpen,
    closeLoginModal,
    isChurchSelectorOpen,
    closeChurchSelector,
  } = useAuth();

  // Scripture Reading State
  const [currentBookId, setCurrentBookId] = useState<string>('MAT');
  const [currentChapter, setCurrentChapter] = useState<number>(4); // Mateo 4 as in mockups
  const [highlightedVerseNumber, setHighlightedVerseNumber] = useState<number | null>(null);

  // Storage & Bookmarks
  const [bookmarks, setBookmarks] = useState<LocalBookmark[]>([]);
  const [recentSearches, setRecentSearches] = useState<string[]>([]);
  const [settings, setSettings] = useState<ReadingSettings>(StorageService.getSettings());

  // Save Verse Modal State
  const [isSaveModalOpen, setIsSaveModalOpen] = useState(false);
  const [targetVerseForSave, setTargetVerseForSave] = useState<{
    text: string;
    reference: string;
    bookId: string;
    bookName: string;
    chapter: number;
    verse: number;
    translation?: string;
    existingBookmark?: LocalBookmark | null;
  } | null>(null);

  // Share Verse Modal State
  const [isShareModalOpen, setIsShareModalOpen] = useState(false);
  const [shareModalContent, setShareModalContent] = useState<ShareContent | null>(null);

  // AI Mentor input verse
  const [mentorVerse, setMentorVerse] = useState<BibleVerse | null>(null);

  // Toast Notification
  const [toastMessage, setToastMessage] = useState<string | null>(null);

  useEffect(() => {
    // Initialize and seed the 3 Bible translations into IndexedDB local
    initBibleDatabase()
      .then(() => {
        try {
          localStorage.setItem('sanctuary_bible_imported', 'true');
        } catch (_) {}
        // Automatically start background downloading of all Bible verses across translations
        startFullDownload().catch((err) => console.warn('Background sync notice:', err));
      })
      .catch((err) => console.error('Error init DB:', err));

    // Load initial stored bookmarks and recent searches
    const bms = StorageService.getBookmarks();
    setBookmarks(bms);
    setRecentSearches(StorageService.getRecentSearches());
  }, []);

  // Hash-based routing for Admin Hub deep-links (e.g. #admin/sermons, #admin/events, #admin/memberships, #admin/food-court, #pulpit)
  useEffect(() => {
    const handleHash = () => {
      const raw = window.location.hash.replace(/^#\/?/, '');
      if (raw.startsWith('admin/')) {
        const sub = raw.replace('admin/', '') as AdminSubTab;
        setAdminSubTab(sub);
        setActiveTab('admin-hub');
      } else if (raw === 'admin' || raw === 'admin-hub') {
        setActiveTab('admin-hub');
      } else if (raw === 'pulpit-mode' || raw === 'pulpit') {
        setAdminSubTab('pulpit');
        setActiveTab('admin-hub');
      } else if (raw === 'sermons' || raw === 'predicas') {
        setAdminSubTab('sermons');
        setActiveTab('admin-hub');
      } else if (raw === 'events' || raw === 'eventos') {
        setAdminSubTab('events');
        setActiveTab('admin-hub');
      } else if (raw === 'annexes' || raw === 'anexos' || raw === 'sedes') {
        setAdminSubTab('annexes');
        setActiveTab('admin-hub');
      } else if (raw === 'cells' || raw === 'celulas') {
        setAdminSubTab('cells');
        setActiveTab('admin-hub');
      } else if (raw === 'hierarchy') {
        setAdminSubTab('annexes');
        setActiveTab('admin-hub');
      } else if (raw === 'security' || raw === 'roles' || raw === 'permisos') {
        setAdminSubTab('roles');
        setActiveTab('admin-hub');
      } else if (raw === 'memberships' || raw === 'membresias') {
        setAdminSubTab('memberships');
        setActiveTab('admin-hub');
      } else if (raw === 'food-court' || raw === 'cafeteria' || raw === 'kiosko') {
        setAdminSubTab('food-court');
        setActiveTab('admin-hub');
      } else if (raw === 'announcements' || raw === 'avisos') {
        setAdminSubTab('announcements');
        setActiveTab('admin-hub');
      }
    };

    handleHash();
    window.addEventListener('hashchange', handleHash);
    return () => window.removeEventListener('hashchange', handleHash);
  }, []);

  const toastTimerRef = useRef<ReturnType<typeof setTimeout> | null>(null);

  const hideToast = () => {
    if (toastTimerRef.current) {
      clearTimeout(toastTimerRef.current);
      toastTimerRef.current = null;
    }
    setToastMessage(null);
  };

  const showToast = (message: string, durationMs = 2800) => {
    if (toastTimerRef.current) {
      clearTimeout(toastTimerRef.current);
    }
    setToastMessage(message);
    toastTimerRef.current = setTimeout(() => {
      setToastMessage((curr) => (curr === message ? null : curr));
      toastTimerRef.current = null;
    }, durationMs);
  };

  // Unified tab & subtab navigation router
  const handleNavigateTab = (tab: ActiveTab, subTab?: AdminSubTab) => {
    if (subTab) {
      setAdminSubTab(subTab);
      setActiveTab('admin-hub');
      window.location.hash = `admin/${subTab}`;
    } else if (tab === 'admin-hierarchy' || tab === 'admin-annexes') {
      setAdminSubTab('annexes');
      setActiveTab('admin-hub');
      window.location.hash = 'admin/annexes';
    } else if (tab === 'admin-cells') {
      setAdminSubTab('cells');
      setActiveTab('admin-hub');
      window.location.hash = 'admin/cells';
    } else if (tab === 'admin-security' || tab === 'admin-roles') {
      setAdminSubTab('roles');
      setActiveTab('admin-hub');
      window.location.hash = 'admin/roles';
    } else if (tab === 'admin-memberships') {
      setAdminSubTab('memberships');
      setActiveTab('admin-hub');
      window.location.hash = 'admin/memberships';
    } else if (tab === 'admin-food-court') {
      setAdminSubTab('food-court');
      setActiveTab('admin-hub');
      window.location.hash = 'admin/food-court';
    } else if (tab === 'admin-announcements') {
      setAdminSubTab('announcements');
      setActiveTab('admin-hub');
      window.location.hash = 'admin/announcements';
    } else if (tab === 'admin-sermons') {
      setAdminSubTab('sermons');
      setActiveTab('admin-hub');
      window.location.hash = 'admin/sermons';
    } else if (tab === 'admin-events' || tab === 'events') {
      setAdminSubTab('events');
      setActiveTab('admin-hub');
      window.location.hash = 'admin/events';
    } else if (tab === 'pulpit-mode') {
      setAdminSubTab('pulpit');
      setActiveTab('admin-hub');
      window.location.hash = 'admin/pulpit';
    } else if (tab === 'admin-hub') {
      setActiveTab('admin-hub');
    } else {
      setActiveTab(tab);
      if (tab === 'home') {
        window.location.hash = '';
      }
    }
  };

  // Handle navigating directly to book & chapter
  const handleSelectBookAndChapter = (bookId: string, chapter: number, verseNum?: number) => {
    setCurrentBookId(bookId);
    setCurrentChapter(chapter);
    if (verseNum) {
      setHighlightedVerseNumber(verseNum);
    } else {
      setHighlightedVerseNumber(null);
    }
    setActiveTab('scripture');
  };

  // Open Save Verse Modal from reader or saved views
  const handleOpenSaveModal = (verse: BibleVerse, existingBookmark?: LocalBookmark) => {
    setTargetVerseForSave({
      text: verse.text,
      reference: `${verse.bookName} ${verse.chapter}:${verse.verse}`,
      bookId: verse.bookId,
      bookName: verse.bookName,
      chapter: verse.chapter,
      verse: verse.verse,
      translation: settings.translation,
      existingBookmark: existingBookmark || null
    });
    setIsSaveModalOpen(true);
  };

  // Open Save Verse Modal with custom raw text/reference (e.g. from devotional or home)
  const handleOpenSaveModalRaw = (
    text: string,
    reference: string,
    bookId?: string,
    chapter?: number,
    verse?: number,
    translation?: string
  ) => {
    setTargetVerseForSave({
      text,
      reference,
      bookId: bookId || 'JHN',
      bookName: reference.split(' ')[0] || 'Biblia',
      chapter: chapter || 1,
      verse: verse || 1,
      translation: translation || settings.translation,
      existingBookmark: null
    });
    setIsSaveModalOpen(true);
  };

  // Confirm save in Drift / Storage layer
  const handleConfirmSaveBookmark = (data: {
    customTitle: string;
    personalNote: string;
    colorHex: HighlightColor;
    translation?: string;
  }) => {
    if (!targetVerseForSave) return;

    const saved = StorageService.saveBookmark({
      id: targetVerseForSave.existingBookmark?.id,
      book_name: targetVerseForSave.bookName,
      book_id: targetVerseForSave.bookId,
      chapter: targetVerseForSave.chapter,
      verse: targetVerseForSave.verse,
      text: targetVerseForSave.text,
      color_hex: data.colorHex,
      custom_title: data.customTitle,
      personal_note: data.personalNote || null,
      translation: data.translation || targetVerseForSave.translation || settings.translation
    });

    // Refresh state
    setBookmarks(StorageService.getBookmarks());
    showToast(`"${data.customTitle}" (${saved.translation || settings.translation}) guardado en el Santuario`);
  };

  const handleDeleteBookmark = (id: string) => {
    StorageService.deleteBookmark(id);
    setBookmarks(StorageService.getBookmarks());
  };

  const handleEditBookmark = (bm: LocalBookmark) => {
    setTargetVerseForSave({
      text: bm.text,
      reference: `${bm.book_name} ${bm.chapter}:${bm.verse}`,
      bookId: bm.book_id || 'JHN',
      bookName: bm.book_name,
      chapter: bm.chapter,
      verse: bm.verse,
      translation: bm.translation || settings.translation,
      existingBookmark: bm
    });
    setIsSaveModalOpen(true);
  };

  const handleAskAIMentor = (verse: BibleVerse) => {
    setMentorVerse(verse);
    setActiveTab('ai-mentor');
  };

  const handlePerformSearchText = (query: string) => {
    const updated = StorageService.addRecentSearch(query);
    setRecentSearches(updated);

    // If query matches a book name, jump to that book
    const currentBooks = getLocalBooksSync(settings.translation);
    const matchedBook = currentBooks.find(
      (b) =>
        b.name.toLowerCase().includes(query.toLowerCase()) ||
        b.englishName.toLowerCase().includes(query.toLowerCase())
    );

    if (matchedBook) {
      handleSelectBookAndChapter(matchedBook.id, 1);
      showToast(`Mostrando ${matchedBook.name}`);
    } else {
      showToast(`Búsqueda: "${query}"`);
    }
  };

  const handleUpdateSettings = (newSettings: Partial<ReadingSettings>) => {
    const updated = { ...settings, ...newSettings };
    setSettings(updated);
    StorageService.saveSettings(updated);
  };

  const handleSplashComplete = () => {
    setShowSplash(false);
    try {
      const seen = localStorage.getItem(COACHMARK_STORAGE_KEY);
      if (!seen) {
        setShowCoachMark(true);
      }
    } catch {
      setShowCoachMark(true);
    }
  };

  const isDark = settings.themeMode === 'dark';
  const isSepia = settings.themeMode === 'sepia';

  const appBgClass = isDark
    ? 'bg-[#0B0F19] text-[#F1F3F9]'
    : isSepia
    ? 'bg-[#F5EFE6] text-[#2D2319]'
    : 'bg-[#FAF8F5] text-[#1B1C19]';

  return (
    <div className={`${appBgClass} min-h-screen flex flex-col font-body-ui antialiased selection:bg-[#F25C05] selection:text-white transition-colors duration-200`}>
          {/* El-Shaddai Animated Splash Screen */}
          {showSplash && (
            <SplashScreen
              onComplete={handleSplashComplete}
              currentTheme={settings.themeMode}
            />
          )}

          {/* Top Application Bar */}
          <TopAppBar
            onToggleDrawer={() => setIsDrawerOpenMobile(!isDrawerOpenMobile)}
            activeTab={activeTab}
            onNavigateTab={handleNavigateTab}
            savedCount={bookmarks.length}
            currentBookName={getBookByIdOrNumber(currentBookId, settings.translation).name}
            currentChapter={currentChapter}
            currentTheme={settings.themeMode}
            onOpenSettings={() => setIsQuickSettingsOpen(true)}
            isSettingsOpen={isQuickSettingsOpen}
          />

      {/* Main Layout Area: Desktop Sidebar + Content Canvas */}
      <div className="flex flex-1 overflow-hidden relative">
        {/* Navigation Drawer (Desktop sidebar & Mobile drawer) */}
        <NavigationDrawer
          isOpenMobile={isDrawerOpenMobile}
          onCloseMobile={() => setIsDrawerOpenMobile(false)}
          activeTab={activeTab}
          adminSubTab={adminSubTab}
          onSelectTab={handleNavigateTab}
          savedCount={bookmarks.length}
          onOpenCoachMark={() => setShowCoachMark(true)}
          onOpenFeedback={() => setIsFeedbackOpen(true)}
          onOpenSettings={() => setIsQuickSettingsOpen(true)}
          currentTheme={settings.themeMode}
          onThemeChange={(theme) => handleUpdateSettings({ themeMode: theme })}
          onToast={showToast}
        />

        {/* Content Canvas based on Active Tab */}
        <main
          id="main-content-canvas"
          className="flex-1 overflow-y-auto pb-24 md:pb-8 flex flex-col items-center w-full"
        >
          {activeTab === 'home' && (
            <HomeView
              onNavigateTab={handleNavigateTab}
              onNavigateScripture={(bookId, chapter, verseNum) =>
                handleSelectBookAndChapter(bookId, chapter, verseNum)
              }
              onOpenSaveModal={handleOpenSaveModalRaw}
              onShareVerse={(content) => {
                setShareModalContent(content);
                setIsShareModalOpen(true);
              }}
              onAskAIMentor={handleAskAIMentor}
              onToast={showToast}
              bookmarksCount={bookmarks.length}
              lastReadBookId={currentBookId}
              lastReadChapter={currentChapter}
              currentTheme={settings.themeMode}
            />
          )}

          {activeTab === 'scripture' && (
            <ReaderView
              currentBookId={currentBookId}
              currentChapter={currentChapter}
              onNavigateChapter={handleSelectBookAndChapter}
              bookmarks={bookmarks}
              onOpenSaveModal={handleOpenSaveModal}
              onAskAIMentor={handleAskAIMentor}
              onToast={showToast}
              settings={settings}
              onUpdateSettings={handleUpdateSettings}
              highlightedVerseNumber={highlightedVerseNumber}
              onShareVerse={(content) => {
                setShareModalContent(content);
                setIsShareModalOpen(true);
              }}
              onOpenMap={(itineraryId, waypointId) => {
                if (itineraryId) setSelectedMapItineraryId(itineraryId);
                if (waypointId) setSelectedMapWaypointId(waypointId);
                setActiveTab('maps');
              }}
            />
          )}

          {activeTab === 'maps' && (
            <div className="w-full h-full flex-1 flex flex-col">
              <BiblicalMapsView
                initialItineraryId={selectedMapItineraryId}
                initialWaypointId={selectedMapWaypointId}
                onSelectScripture={(bookId, chapter, verse) => {
                  handleSelectBookAndChapter(bookId, chapter, verse);
                }}
                onToast={showToast}
                currentTheme={settings.themeMode}
              />
            </div>
          )}

          {activeTab === 'library' && (
            <SearchView
              onSelectBookAndChapter={handleSelectBookAndChapter}
              recentSearches={recentSearches}
              onPerformSearchText={handlePerformSearchText}
              currentTheme={settings.themeMode}
              currentTranslation={settings.translation}
            />
          )}

          {activeTab === 'saved' && (
            <SavedVersesView
              bookmarks={bookmarks}
              onSelectVerse={(bookId, chapter, verse) =>
                handleSelectBookAndChapter(bookId, chapter, verse)
              }
              onEditBookmark={handleEditBookmark}
              onDeleteBookmark={handleDeleteBookmark}
              onNavigateToScripture={() => setActiveTab('scripture')}
              onToast={showToast}
              onShareVerse={(content) => {
                setShareModalContent(content);
                setIsShareModalOpen(true);
              }}
              currentTheme={settings.themeMode}
            />
          )}

          {(activeTab === 'devotional' || activeTab === 'widgets') && (
            <LockscreenWidgetView
              onNavigateToScripture={(bookId, chapter, verse) =>
                handleSelectBookAndChapter(bookId, chapter, verse)
              }
              onOpenSaveModal={handleOpenSaveModalRaw}
              onToast={showToast}
              onShareVerse={(content) => {
                setShareModalContent(content);
                setIsShareModalOpen(true);
              }}
              currentTheme={settings.themeMode}
            />
          )}

          {activeTab === 'ai-mentor' && (
            <AIMentorView
              initialVerse={mentorVerse}
              onNavigateToVerse={(bookId, chapter, verse) =>
                handleSelectBookAndChapter(bookId, chapter, verse)
              }
              onOpenSaveModal={handleOpenSaveModalRaw}
              currentTheme={settings.themeMode}
            />
          )}

          {(activeTab === 'admin-hub' ||
            activeTab === 'events' ||
            activeTab === 'pulpit-mode' ||
            activeTab.startsWith('admin-')) && (
            <ChurchAdminHub
              initialTab={
                adminSubTab === 'hierarchy' || adminSubTab === 'annexes'
                  ? 'annexes'
                  : adminSubTab === 'cells'
                  ? 'cells'
                  : adminSubTab === 'security' || adminSubTab === 'roles'
                  ? 'roles'
                  : (adminSubTab as any)
              }
              onNavigateTab={(tab) => {
                const mappedSub =
                  tab === 'annexes' ? 'annexes' : tab === 'roles' ? 'roles' : tab;
                setAdminSubTab(mappedSub as AdminSubTab);
                window.location.hash = `admin/${tab}`;
              }}
              onNavigateToScripture={(bookId, chapter, verse) =>
                handleSelectBookAndChapter(bookId, chapter, verse)
              }
              onToast={showToast}
              currentTheme={settings.themeMode}
              onNavigateHome={() => {
                window.location.hash = '';
                handleNavigateTab('home');
              }}
            />
          )}
        </main>
      </div>

      {/* Mobile Bottom Navigation Bar */}
      <BottomNavBar
        activeTab={activeTab}
        onSelectTab={(tab) => handleNavigateTab(tab)}
        savedCount={bookmarks.length}
        currentTheme={settings.themeMode}
      />

      {/* Modal: Guardar Versículo (Pixel-perfect match to Image 1) */}
      <SaveVerseModal
        isOpen={isSaveModalOpen}
        onClose={() => setIsSaveModalOpen(false)}
        onSave={handleConfirmSaveBookmark}
        verseText={targetVerseForSave?.text || ''}
        verseReference={targetVerseForSave?.reference || ''}
        initialBookmark={targetVerseForSave?.existingBookmark}
        currentTheme={settings.themeMode}
        translation={targetVerseForSave?.translation || settings.translation}
      />

      {/* Modal: Compartir Versículo Multi-canal (WhatsApp, Telegram, Copiar, Imagen) */}
      <ShareModal
        isOpen={isShareModalOpen}
        content={shareModalContent}
        onClose={() => setIsShareModalOpen(false)}
        onToast={showToast}
        currentTheme={settings.themeMode}
      />

      {/* Modal: Ajustes Rápidos de Lectura, Tipografía y Libro */}
      <QuickSettingsModal
        isOpen={isQuickSettingsOpen}
        onClose={() => setIsQuickSettingsOpen(false)}
        settings={settings}
        onUpdateSettings={handleUpdateSettings}
        currentBookId={currentBookId}
        currentChapter={currentChapter}
        onSelectBookAndChapter={(bookId, chapter) => {
          handleSelectBookAndChapter(bookId, chapter);
          setIsQuickSettingsOpen(false);
        }}
        onToast={showToast}
      />

      {/* First-time Onboarding & Coach Mark Guide Overlay */}
      <CoachMarkOverlay
        isOpen={showCoachMark}
        onClose={() => setShowCoachMark(false)}
        onNavigateTab={(tab) => setActiveTab(tab)}
        currentTheme={settings.themeMode}
        onOpenFeedback={() => setIsFeedbackOpen(true)}
      />

      {/* Pantalla Completa: Reporte de Errores y Sugerencias */}
      <FeedbackModal
        isOpen={isFeedbackOpen}
        onClose={() => setIsFeedbackOpen(false)}
        currentTheme={settings.themeMode}
        onToast={showToast}
        currentTranslation={settings.translation}
        activeTabName={activeTab === 'home' ? 'Inicio' : activeTab === 'scripture' ? 'Lectura Bíblica' : activeTab === 'maps' ? 'Mapas Bíblicos' : activeTab === 'events' ? 'Prédicas & Eventos' : activeTab === 'saved' ? 'Guardados' : activeTab === 'library' ? 'Biblioteca' : 'Mentor IA'}
      />

      {/* Offline Bible Background Synchronizer & Indicator */}
      <OfflineDownloadManager
        onToast={showToast}
        onCloseToast={hideToast}
        currentTranslation={settings.translation}
      />

      {/* Global Toast Notification with auto & manual dismiss */}
      {toastMessage && (
        <div
          id="global-app-toast"
          className="fixed bottom-20 md:bottom-8 right-1/2 translate-x-1/2 md:translate-x-0 md:right-8 z-50 bg-[#0B2B68] text-white px-4 sm:px-5 py-2.5 sm:py-3 rounded-full shadow-2xl border border-[#F25C05]/60 font-body-ui text-xs sm:text-sm font-semibold flex items-center gap-2.5 animate-in fade-in slide-in-from-bottom-3 duration-200"
        >
          <span className="w-2 h-2 rounded-full bg-[#F25C05] animate-ping shrink-0" />
          <span className="leading-snug">{toastMessage}</span>
          <button
            onClick={hideToast}
            className="ml-1 p-1 rounded-full hover:bg-white/20 text-white/80 hover:text-white transition-colors cursor-pointer"
            title="Cerrar notificación"
            aria-label="Cerrar notificación"
          >
            <X className="w-3.5 h-3.5" />
          </button>
        </div>
      )}

      {/* Modal: Login & Registration View */}
      <LoginView
        isOpen={isLoginModalOpen}
        onClose={closeLoginModal}
        onToast={showToast}
        currentTheme={settings.themeMode}
        isModal={true}
      />

      {/* Modal: Multi-Tenant Church & Annex Selector */}
      <ChurchSelectorView
        isOpen={isChurchSelectorOpen}
        onClose={closeChurchSelector}
        onToast={showToast}
        currentTheme={settings.themeMode}
        isModal={true}
      />
    </div>
  );
}

export default function App() {
  return (
    <AuthProvider>
      <AppContent />
    </AuthProvider>
  );
}
