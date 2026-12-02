import React, { useState, useRef, useEffect, useMemo } from 'react';
import { useNavigate, useLocation, useOutletContext } from 'react-router-dom';
import { useAdmin } from '../../context/AdminContext';
import { useThemeLanguage } from '../../context/ThemeLanguageContext';
import { formatTimeAgo } from '../../lib/utils';
import {
  Menu,
  X,
  Plus,
  Search,
  RotateCw,
  Bell,
  Clock,
  CheckCircle2,
  ArrowRight,
  Utensils,
  Inbox,
  Layers,
  Users,
} from 'lucide-react';

interface AdminHeaderProps {
  title?: string;
  subtitle?: string;
  actionLabel?: string;
  onAction?: () => void;
  actionIcon?: React.ComponentType<{ className?: string }>;
  showSearch?: boolean;
  onSearchChange?: (val: string) => void;
  searchValue?: string;
  searchPlaceholder?: string;
  onToggleMobileMenu?: () => void;
}

const READ_NOTIFS_STORAGE_KEY = 'calora_admin_read_notifs';

export const AdminHeader: React.FC<AdminHeaderProps> = ({
  title,
  actionLabel,
  onAction,
  actionIcon: ActionIcon = Plus,
  showSearch = true,
  onSearchChange,
  searchValue,
  searchPlaceholder,
  onToggleMobileMenu,
}) => {
  const {
    searchQuery,
    setSearchQuery,
    stats,
    requests,
    foods,
    categories,
    users,
    activities,
    isLoading,
    refreshAll,
  } = useAdmin();
  const { language, setLanguage, t } = useThemeLanguage();
  const navigate = useNavigate();
  const location = useLocation();

  const outletCtx = useOutletContext<{ onToggleMobileMenu?: () => void } | null>();
  const toggleMobileNav = onToggleMobileMenu || outletCtx?.onToggleMobileMenu;

  const currentSearch = searchValue !== undefined ? searchValue : searchQuery;
  const searchInputRef = useRef<HTMLInputElement>(null);
  const searchContainerRef = useRef<HTMLDivElement>(null);
  const notifContainerRef = useRef<HTMLDivElement>(null);

  const [isSearchOpen, setIsSearchOpen] = useState(false);
  const [isNotifOpen, setIsNotifOpen] = useState(false);
  const [readNotifIds, setReadNotifIds] = useState<string[]>(() => {
    try {
      const saved = localStorage.getItem(READ_NOTIFS_STORAGE_KEY);
      return saved ? (JSON.parse(saved) as string[]) : [];
    } catch {
      return [];
    }
  });

  const handleSearch = (val: string) => {
    if (onSearchChange) {
      onSearchChange(val);
    } else {
      setSearchQuery(val);
    }
    if (val.trim().length > 0) {
      setIsSearchOpen(true);
    }
  };

  // Close popovers on outside click or Escape, and on navigation
  useEffect(() => {
    setIsSearchOpen(false);
    setIsNotifOpen(false);
  }, [location.pathname, location.search]);

  useEffect(() => {
    const handleClickOutside = (e: MouseEvent) => {
      if (
        notifContainerRef.current &&
        !notifContainerRef.current.contains(e.target as Node)
      ) {
        setIsNotifOpen(false);
      }
      if (
        searchContainerRef.current &&
        !searchContainerRef.current.contains(e.target as Node)
      ) {
        setIsSearchOpen(false);
      }
    };
    const handleKeyDown = (e: KeyboardEvent) => {
      if (e.key === 'Escape') {
        setIsNotifOpen(false);
        setIsSearchOpen(false);
      }
    };
    document.addEventListener('mousedown', handleClickOutside);
    window.addEventListener('keydown', handleKeyDown);
    return () => {
      document.removeEventListener('mousedown', handleClickOutside);
      window.removeEventListener('keydown', handleKeyDown);
    };
  }, []);

  // Pending food requests for live Notification Center
  const pendingRequests = useMemo(
    () => requests.filter((r) => r.status === 'pending'),
    [requests]
  );

  const unreadPendingCount = useMemo(
    () => pendingRequests.filter((r) => !readNotifIds.includes(r.id)).length,
    [pendingRequests, readNotifIds]
  );

  const recentActivities = useMemo(() => activities.slice(0, 4), [activities]);
  const unreadActivityCount = useMemo(
    () => recentActivities.filter((a) => !readNotifIds.includes(a.id)).length,
    [recentActivities, readNotifIds]
  );
  const totalUnread = unreadPendingCount + unreadActivityCount;

  const persistReadIds = (nextIds: string[]) => {
    const trimmed = nextIds.slice(-100);
    setReadNotifIds(trimmed);
    try {
      localStorage.setItem(READ_NOTIFS_STORAGE_KEY, JSON.stringify(trimmed));
    } catch {
      // ignore storage errors
    }
  };

  const handleMarkAllRead = () => {
    const allIds = Array.from(
      new Set([
        ...readNotifIds,
        ...pendingRequests.map((r) => r.id),
        ...recentActivities.map((a) => a.id),
      ])
    );
    persistReadIds(allIds);
  };

  const handleOpenPendingRequest = (requestId: string) => {
    if (!readNotifIds.includes(requestId)) {
      persistReadIds([...readNotifIds, requestId]);
    }
    setIsNotifOpen(false);
    navigate(`/food-requests?id=${encodeURIComponent(requestId)}`);
  };

  // Cross-section quick matches for Search Enter + Dropdown
  type QuickMatch = {
    id: string;
    label: string;
    meta: string;
    type: 'request' | 'food' | 'category' | 'user';
    route: string;
  };

  const quickMatches = useMemo<QuickMatch[]>(() => {
    const q = currentSearch.trim().toLowerCase();
    if (q.length < 1) return [];

    const hits: QuickMatch[] = [];

    requests.forEach((r) => {
      if (
        r.food_name.toLowerCase().includes(q) ||
        (r.submitter_name && r.submitter_name.toLowerCase().includes(q)) ||
        (r.category && r.category.toLowerCase().includes(q))
      ) {
        hits.push({
          id: `req-${r.id}`,
          label: r.food_name,
          meta: `${language === 'id' ? 'Permintaan' : 'Request'} · ${r.calories} kcal`,
          type: 'request',
          route: `/food-requests?id=${encodeURIComponent(r.id)}`,
        });
      }
    });

    foods.forEach((f) => {
      if (
        f.name.toLowerCase().includes(q) ||
        (f.category && f.category.toLowerCase().includes(q))
      ) {
        hits.push({
          id: `food-${f.id}`,
          label: f.name,
          meta: `${f.category || 'Food'} · ${f.calories} kcal`,
          type: 'food',
          route: '/foods',
        });
      }
    });

    categories.forEach((c) => {
      if (c.name.toLowerCase().includes(q)) {
        hits.push({
          id: `cat-${c.id}`,
          label: c.name,
          meta: language === 'id' ? 'Kategori' : 'Category',
          type: 'category',
          route: '/categories',
        });
      }
    });

    users.forEach((u) => {
      if (
        u.name.toLowerCase().includes(q) ||
        (u.email && u.email.toLowerCase().includes(q))
      ) {
        hits.push({
          id: `user-${u.id}`,
          label: u.name,
          meta: u.email || (u.is_premium ? 'Calora Pro' : 'Member'),
          type: 'user',
          route: '/users',
        });
      }
    });

    return hits.slice(0, 6);
  }, [currentSearch, requests, foods, categories, users, language]);

  const handleSelectQuickMatch = (hit: QuickMatch) => {
    setIsSearchOpen(false);
    if (hit.type !== 'request') {
      setSearchQuery(currentSearch.trim());
    }
    navigate(hit.route);
    searchInputRef.current?.blur();
  };

  const handleSearchSubmit = (e: React.FormEvent) => {
    e.preventDefault();
    const q = currentSearch.trim();
    setIsSearchOpen(false);
    searchInputRef.current?.blur();

    if (!q) return;

    // On Food Requests page: focus the first matching submission in the inspector
    if (location.pathname.startsWith('/food-requests')) {
      const matchedReq = requests.find(
        (r) =>
          r.food_name.toLowerCase().includes(q.toLowerCase()) ||
          (r.submitter_name && r.submitter_name.toLowerCase().includes(q.toLowerCase()))
      );
      if (matchedReq) {
        navigate(`/food-requests?id=${encodeURIComponent(matchedReq.id)}`, {
          replace: true,
        });
      }
      return;
    }

    // Pages that already filter inline by search
    if (
      location.pathname.startsWith('/foods') ||
      location.pathname.startsWith('/categories') ||
      location.pathname.startsWith('/users') ||
      location.pathname.startsWith('/analytics')
    ) {
      return;
    }

    // On Dashboard or Settings: jump cleanly to the best matching section
    if (quickMatches.length > 0) {
      const top = quickMatches[0];
      if (top.type !== 'request') {
        setSearchQuery(q);
      }
      navigate(top.route);
    } else {
      setSearchQuery(q);
      navigate('/foods');
    }
  };

  return (
    <header className="w-full flex flex-wrap sm:flex-nowrap items-center justify-between gap-3 sm:gap-4 mb-6 transition-colors select-none relative z-30">
      {/* ── LEFT: PAGE TITLE ── */}
      <div className="flex items-center space-x-3 shrink-0">
        {toggleMobileNav && (
          <button
            onClick={toggleMobileNav}
            title="Open menu"
            aria-label="Open menu"
            className="md:hidden p-2 rounded-[10px] text-stone-600 dark:text-stone-300 hover:text-stone-900 dark:hover:text-white hover:bg-black/5 dark:hover:bg-white/5 cursor-pointer transition-colors"
          >
            <Menu className="w-5 h-5 stroke-[1.8]" />
          </button>
        )}

        <h1 className="text-[24px] sm:text-[26px] font-bold text-[#111813] dark:text-[#F3F5EF] tracking-tight leading-none">
          {title || t('consoleTitle')}
        </h1>
      </div>

      {/* ── CENTER: ENTER-SUBMITTABLE SEARCH PILL + QUICK RESULTS ── */}
      {showSearch && (
        <div
          ref={searchContainerRef}
          className="relative order-3 sm:order-2 w-full sm:w-auto sm:flex-1 sm:max-w-[330px] lg:max-w-[360px] sm:mx-2"
        >
          <form onSubmit={handleSearchSubmit} className="relative">
            <Search
              strokeWidth={1.9}
              className="w-4 h-4 absolute left-3.5 top-1/2 -translate-y-1/2 text-[#526056] dark:text-stone-400 pointer-events-none"
            />
            <input
              ref={searchInputRef}
              type="text"
              value={currentSearch}
              onFocus={() => {
                if (currentSearch.trim().length > 0) setIsSearchOpen(true);
              }}
              onChange={(e) => handleSearch(e.target.value)}
              placeholder={
                searchPlaceholder ||
                (language === 'id'
                  ? 'Cari makanan, kategori, pengguna...'
                  : 'Search foods, categories, users...')
              }
              aria-label={t('searchPlaceholder')}
              className="w-full h-[40px] bg-white dark:bg-[#181E19] border border-[#DCE5DD] dark:border-[#2A342B] text-xs font-normal text-[#111813] dark:text-[#F3F5EF] placeholder-[#526056] dark:placeholder-stone-400 rounded-full pl-[38px] pr-8 focus-visible:outline-none focus-visible:ring-2 focus-visible:ring-[#22C55E]/40 focus:border-[#22C55E] transition-all"
            />
            {currentSearch && (
              <button
                type="button"
                onClick={() => {
                  handleSearch('');
                  setSearchQuery('');
                  setIsSearchOpen(false);
                }}
                aria-label="Clear search"
                className="absolute right-3 top-1/2 -translate-y-1/2 text-[#526056] hover:text-[#111813] dark:hover:text-white cursor-pointer"
              >
                <X className="w-3.5 h-3.5 stroke-[2]" />
              </button>
            )}
          </form>

          {/* Quick Jump Dropdown when typing */}
          {isSearchOpen && currentSearch.trim().length >= 2 && (
            <div className="absolute left-0 right-0 mt-2 bg-white dark:bg-[#181E19] border border-[#E3EAE5] dark:border-[#2A342B] rounded-2xl shadow-xl overflow-hidden z-50 animate-row-in">
              {quickMatches.length === 0 ? (
                <div className="px-4 py-3 text-xs text-[#6F7E72] dark:text-[#98A89A]">
                  {language === 'id'
                    ? `Tidak ada hasil untuk "${currentSearch.trim()}"`
                    : `No matches for "${currentSearch.trim()}"`}
                </div>
              ) : (
                <div className="divide-y divide-[#F0F4F0] dark:divide-[#243025]">
                  {quickMatches.map((hit) => {
                    const Icon =
                      hit.type === 'request'
                        ? Inbox
                        : hit.type === 'category'
                        ? Layers
                        : hit.type === 'user'
                        ? Users
                        : Utensils;
                    return (
                      <button
                        key={hit.id}
                        type="button"
                        onClick={() => handleSelectQuickMatch(hit)}
                        className="w-full px-3.5 py-2.5 flex items-center justify-between gap-2.5 text-left hover:bg-[#F4F7F4] dark:hover:bg-[#202820] transition-colors cursor-pointer"
                      >
                        <div className="flex items-center space-x-2.5 min-w-0">
                          <div className="w-7 h-7 rounded-lg bg-[#F1F7ED] dark:bg-[#163220] text-[#15803D] dark:text-[#4ADE80] flex items-center justify-center shrink-0">
                            <Icon className="w-3.5 h-3.5" />
                          </div>
                          <div className="min-w-0">
                            <p className="text-xs font-semibold text-[#0B1B10] dark:text-white truncate">
                              {hit.label}
                            </p>
                            <p className="text-[11px] text-[#6F7E72] dark:text-[#98A89A] truncate">
                              {hit.meta}
                            </p>
                          </div>
                        </div>
                        <ArrowRight className="w-3.5 h-3.5 text-[#8E9B90] shrink-0" />
                      </button>
                    );
                  })}
                  <div className="px-3.5 py-2 bg-[#FAFBF9] dark:bg-[#141A15] text-[10px] font-medium text-[#6F7E72] dark:text-[#98A89A] flex items-center justify-between">
                    <span>
                      {language === 'id'
                        ? 'Tekan Enter untuk membuka'
                        : 'Press Enter to jump'}
                    </span>
                    <kbd className="px-1.5 py-0.5 rounded bg-white dark:bg-[#202820] border border-[#DCE5DD] dark:border-[#2D382D] text-[10px] font-semibold">
                      Enter
                    </kbd>
                  </div>
                </div>
              )}
            </div>
          )}
        </div>
      )}

      {/* ── RIGHT: 40px CONTROLS (EN|ID + Sync + Notification Popover + CTA) ── */}
      <div className="flex items-center space-x-3 shrink-0 order-2 sm:order-3">
        <div
          role="group"
          aria-label="Language switcher"
          className="h-[40px] w-[88px] rounded-[10px] bg-white dark:bg-[#181E19] border border-[#E2E8E3] dark:border-[#2A342B] p-1 flex items-center"
        >
          <button
            type="button"
            onClick={() => setLanguage('en')}
            aria-pressed={language === 'en'}
            className={`flex-1 h-full rounded-[7px] text-xs font-semibold transition-all cursor-pointer focus-visible:outline-none focus-visible:ring-2 focus-visible:ring-[#22C55E]/50 ${
              language === 'en'
                ? 'bg-[#0E2315] text-white dark:bg-[#B8FF3B] dark:text-[#0C2417]'
                : 'text-[#526056] dark:text-stone-400 hover:text-[#111813] dark:hover:text-white'
            }`}
          >
            EN
          </button>
          <button
            type="button"
            onClick={() => setLanguage('id')}
            aria-pressed={language === 'id'}
            className={`flex-1 h-full rounded-[7px] text-xs font-semibold transition-all cursor-pointer focus-visible:outline-none focus-visible:ring-2 focus-visible:ring-[#22C55E]/50 ${
              language === 'id'
                ? 'bg-[#0E2315] text-white dark:bg-[#B8FF3B] dark:text-[#0C2417]'
                : 'text-[#526056] dark:text-stone-400 hover:text-[#111813] dark:hover:text-white'
            }`}
          >
            ID
          </button>
        </div>

        <button
          type="button"
          onClick={() => refreshAll()}
          title={t('syncData')}
          aria-label={t('syncData')}
          className="w-[40px] h-[40px] rounded-[10px] bg-white dark:bg-[#181E19] border border-[#E2E8E3] dark:border-[#2A342B] hover:bg-[#EDF4ED] dark:hover:bg-[#202820] flex items-center justify-center text-[#111813] dark:text-stone-200 transition-all cursor-pointer active:scale-95 focus-visible:outline-none focus-visible:ring-2 focus-visible:ring-[#22C55E]/50"
        >
          <RotateCw
            strokeWidth={1.9}
            className={`w-4 h-4 ${
              isLoading ? 'animate-spin text-[#16A34A] dark:text-[#B8FF3B]' : ''
            }`}
          />
        </button>

        {/* Interactive Notification Center */}
        <div ref={notifContainerRef} className="relative">
          <button
            type="button"
            onClick={() => {
              setIsNotifOpen((prev) => !prev);
              setIsSearchOpen(false);
            }}
            aria-expanded={isNotifOpen}
            aria-haspopup="dialog"
            title={
              language === 'id'
                ? `${stats.pendingRequests} permintaan menunggu`
                : `${stats.pendingRequests} pending requests`
            }
            aria-label={t('alerts')}
            className={`relative w-[40px] h-[40px] rounded-[10px] border flex items-center justify-center transition-all cursor-pointer active:scale-95 focus-visible:outline-none focus-visible:ring-2 focus-visible:ring-[#22C55E]/50 ${
              isNotifOpen
                ? 'bg-[#EDF4ED] border-[#22C55E]/40 text-[#0B1B10] dark:bg-[#163220] dark:border-[#4ADE80]/40 dark:text-white'
                : 'bg-white dark:bg-[#181E19] border-[#E2E8E3] dark:border-[#2A342B] hover:bg-[#EDF4ED] dark:hover:bg-[#202820] text-[#111813] dark:text-stone-200'
            }`}
          >
            <Bell strokeWidth={1.9} className="w-4 h-4" />
            {totalUnread > 0 && (
              <span
                className="absolute top-2 right-2 w-[7px] h-[7px] rounded-full bg-[#22C55E] pointer-events-none"
                aria-hidden="true"
              />
            )}
          </button>

          {isNotifOpen && (
            <div
              role="dialog"
              aria-label={language === 'id' ? 'Notifikasi Admin' : 'Admin Notifications'}
              className="absolute right-0 mt-2 w-[320px] sm:w-[360px] bg-white dark:bg-[#181E19] border border-[#E3EAE5] dark:border-[#2A342B] rounded-2xl shadow-xl overflow-hidden z-50 animate-row-in"
            >
              {/* Popover Header */}
              <div className="px-4 py-3 border-b border-[#EEF3EE] dark:border-[#243025] flex items-center justify-between gap-2">
                <div className="flex items-center space-x-2">
                  <span className="text-sm font-bold text-[#0B1B10] dark:text-white">
                    {language === 'id' ? 'Notifikasi' : 'Notifications'}
                  </span>
                  {pendingRequests.length > 0 && (
                    <span className="px-2 py-0.5 rounded-full bg-[#EBF7EA] dark:bg-[#163220] text-[#15803D] dark:text-[#4ADE80] text-[11px] font-semibold">
                      {pendingRequests.length}{' '}
                      {language === 'id' ? 'menunggu' : 'pending'}
                    </span>
                  )}
                </div>
                {totalUnread > 0 && (
                  <button
                    type="button"
                    onClick={handleMarkAllRead}
                    className="text-[11px] font-semibold text-[#15803D] dark:text-[#4ADE80] hover:underline cursor-pointer"
                  >
                    {language === 'id' ? 'Tandai dibaca' : 'Mark all read'}
                  </button>
                )}
              </div>

              {/* Body */}
              <div className="max-h-[340px] overflow-y-auto custom-scrollbar divide-y divide-[#F0F4F0] dark:divide-[#243025]">
                {pendingRequests.length === 0 && recentActivities.length === 0 ? (
                  <div className="py-10 px-4 text-center space-y-1.5">
                    <CheckCircle2 className="w-7 h-7 text-[#16A34A] dark:text-[#4ADE80] mx-auto" />
                    <p className="text-xs font-semibold text-[#0B1B10] dark:text-white">
                      {language === 'id'
                        ? 'Semua sudah ditinjau'
                        : 'All caught up'}
                    </p>
                    <p className="text-[11px] text-[#6F7E72] dark:text-[#98A89A]">
                      {language === 'id'
                        ? 'Belum ada notifikasi atau antrean baru.'
                        : 'No pending submissions or recent alerts.'}
                    </p>
                  </div>
                ) : (
                  <>
                    {pendingRequests.slice(0, 5).map((req) => {
                      const isUnread = !readNotifIds.includes(req.id);
                      return (
                        <button
                          key={req.id}
                          type="button"
                          onClick={() => handleOpenPendingRequest(req.id)}
                          className="w-full px-4 py-3 text-left flex items-start justify-between gap-3 hover:bg-[#F7FAF7] dark:hover:bg-[#202820] transition-colors cursor-pointer"
                        >
                          <div className="flex items-start space-x-2.5 min-w-0">
                            <div className="w-8 h-8 rounded-full bg-[#F1F7ED] dark:bg-[#163220] text-[#15803D] dark:text-[#4ADE80] flex items-center justify-center shrink-0 mt-0.5">
                              <Clock className="w-4 h-4 stroke-[1.9]" />
                            </div>
                            <div className="min-w-0">
                              <p className="text-xs font-bold text-[#0B1B10] dark:text-white truncate">
                                {req.food_name}
                              </p>
                              <p className="text-[11px] text-[#6F7E72] dark:text-[#98A89A] truncate mt-0.5">
                                {req.submitter_name || 'Mobile User'} · {req.calories} kcal
                              </p>
                              <span className="text-[10px] text-[#8E9B90] block mt-0.5">
                                {formatTimeAgo(req.created_at, language)}
                              </span>
                            </div>
                          </div>
                          {isUnread && (
                            <span
                              className="w-2 h-2 rounded-full bg-[#22C55E] shrink-0 mt-1.5"
                              aria-label="Unread"
                            />
                          )}
                        </button>
                      );
                    })}

                    {recentActivities.length > 0 && (
                      <div className="bg-[#FAFBF9] dark:bg-[#141A15]">
                        <div className="px-4 pt-2.5 pb-1 text-[10px] font-semibold uppercase tracking-wider text-[#6F7E72] dark:text-[#98A89A]">
                          {language === 'id' ? 'Aktivitas Sesi' : 'Session Activity'}
                        </div>
                        {recentActivities.map((act) => (
                          <div
                            key={act.id}
                            className="px-4 py-2.5 flex items-start justify-between gap-2 text-xs border-t border-[#F0F4F0] dark:border-[#243025]"
                          >
                            <div className="min-w-0">
                              <p className="font-semibold text-[#0B1B10] dark:text-white truncate">
                                {act.title}
                              </p>
                              <p className="text-[11px] text-[#6F7E72] dark:text-[#98A89A] truncate">
                                {act.description}
                              </p>
                            </div>
                            <span className="text-[10px] text-[#8E9B90] shrink-0">
                              {formatTimeAgo(act.timestamp, language)}
                            </span>
                          </div>
                        ))}
                      </div>
                    )}
                  </>
                )}
              </div>

              {/* Footer */}
              <div className="px-4 py-2.5 border-t border-[#EEF3EE] dark:border-[#243025] bg-[#FAFBF9] dark:bg-[#141A15]">
                <button
                  type="button"
                  onClick={() => {
                    setIsNotifOpen(false);
                    navigate('/food-requests');
                  }}
                  className="w-full py-1.5 text-xs font-bold text-[#15803D] dark:text-[#4ADE80] hover:opacity-80 flex items-center justify-center space-x-1 cursor-pointer"
                >
                  <span>
                    {language === 'id'
                      ? 'Lihat semua pengajuan makanan'
                      : 'View all food requests'}
                  </span>
                  <ArrowRight className="w-3.5 h-3.5" />
                </button>
              </div>
            </div>
          )}
        </div>

        {actionLabel && onAction && (
          <button
            type="button"
            onClick={onAction}
            className="h-[40px] px-4 rounded-[10px] bg-[#0E2315] hover:bg-[#183220] dark:bg-[#B8FF3B] dark:hover:brightness-95 text-white dark:text-[#0C2417] text-[13px] font-semibold flex items-center space-x-1.5 transition-all cursor-pointer active:scale-95 focus-visible:outline-none focus-visible:ring-2 focus-visible:ring-[#22C55E]/50"
          >
            <ActionIcon className="w-3.5 h-3.5 text-white dark:text-[#0C2417] stroke-[2.2]" />
            <span>{actionLabel}</span>
          </button>
        )}
      </div>
    </header>
  );
};
