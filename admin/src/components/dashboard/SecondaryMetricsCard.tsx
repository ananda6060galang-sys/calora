import React from 'react';
import { useAdmin } from '../../context/AdminContext';
import { useThemeLanguage } from '../../context/ThemeLanguageContext';
import { useCountUp } from '../../hooks/useCountUp';
import { Link } from 'react-router-dom';
import { Check, Clock, ArrowRight } from 'lucide-react';

export const SecondaryMetricsCard: React.FC = () => {
  const { requests, stats } = useAdmin();
  const { language } = useThemeLanguage();

  const totalRequests = requests.length;
  const animatedTotal = useCountUp(totalRequests, 620);
  const approvedList = requests.filter((r) => r.status === 'approved');
  const pendingList = requests.filter((r) => r.status === 'pending');

  const resolvedCount = Math.max(0, totalRequests - stats.pendingRequests);
  const resolvedPct = totalRequests > 0 ? Math.round((resolvedCount / totalRequests) * 100) : 100;

  const approvedPreview =
    approvedList.length > 0
      ? approvedList
          .slice(0, 2)
          .map((r) => r.food_name)
          .join(' · ')
      : language === 'id'
      ? 'Belum ada disetujui'
      : 'No approved items yet';

  const latestPending = pendingList[0];
  const pendingPreview = latestPending
    ? `${latestPending.food_name} · ${latestPending.calories} kcal`
    : language === 'id'
    ? 'Semua permintaan sudah ditinjau'
    : 'All moderation requests cleared';

  return (
    <div className="rounded-[22px] p-6 bg-[#DCE8DC] dark:bg-[#152218] text-[#111C14] dark:text-white border border-[#C7DAC8] dark:border-[#233627] hover-card-lift flex flex-col justify-between h-full select-none">
      {/* Top Hero & Stacked Summary */}
      <div>
        <div className="flex items-baseline space-x-2">
          <span className="text-[38px] font-bold tracking-tight tabular-nums leading-none text-[#0B1B10] dark:text-white">
            {animatedTotal}
          </span>
          <span className="text-xs font-bold tracking-[0.06em] uppercase text-[#526056] dark:text-[#A3B8A8]">
            {language === 'id' ? 'PERMINTAAN' : 'REQUESTS'}
          </span>
        </div>

        <p className="text-xs font-semibold text-[#166534] dark:text-[#4ADE80] mt-2">
          {language === 'id'
            ? `${stats.approvedRequests} disetujui · ${stats.pendingRequests} menunggu tinjauan`
            : `${stats.approvedRequests} approved · ${stats.pendingRequests} pending review`}
        </p>

        {/* Divider */}
        <div className="border-t border-[#111C14]/10 dark:border-white/10 my-5" />

        {/* Stacked Sub-Rows */}
        <div className="space-y-4">
          <Link
            to="/food-requests"
            className="flex items-start space-x-3.5 group transition-colors rounded-xl p-2 -mx-2 hover:bg-white/40 dark:hover:bg-white/[0.04]"
          >
            <div className="w-9 h-9 rounded-full bg-[#C7DAC8] dark:bg-[#1F3424] text-[#0B1B10] dark:text-[#B8FF3B] flex items-center justify-center shrink-0">
              <Check className="w-4 h-4 stroke-[2.2]" />
            </div>
            <div className="min-w-0">
              <h4 className="text-sm font-bold text-[#111813] dark:text-white group-hover:text-[#15803D] dark:group-hover:text-[#B8FF3B] transition-colors">
                {language === 'id' ? 'Pengajuan Disetujui' : 'Approved Submissions'}
              </h4>
              <p className="text-xs text-[#526056] dark:text-stone-300 truncate mt-0.5">
                {approvedPreview}
              </p>
            </div>
          </Link>

          <Link
            to="/food-requests"
            className="flex items-start space-x-3.5 group transition-colors rounded-xl p-2 -mx-2 hover:bg-white/40 dark:hover:bg-white/[0.04]"
          >
            <div className="w-9 h-9 rounded-full bg-[#C7DAC8] dark:bg-[#1F3424] text-[#0B1B10] dark:text-[#B8FF3B] flex items-center justify-center shrink-0">
              <Clock className="w-4 h-4 stroke-[2]" />
            </div>
            <div className="min-w-0">
              <h4 className="text-sm font-bold text-[#111813] dark:text-white group-hover:text-[#15803D] dark:group-hover:text-[#B8FF3B] transition-colors">
                {language === 'id' ? 'Moderasi Menunggu' : 'Pending Moderation'}
              </h4>
              <p className="text-xs text-[#526056] dark:text-stone-300 truncate mt-0.5">
                {pendingPreview}
              </p>
            </div>
          </Link>
        </div>
      </div>

      {/* Bottom Moderation Completion Bar & Action Link */}
      <div className="pt-5 mt-5 border-t border-[#111C14]/10 dark:border-white/10 space-y-3">
        <div>
          <div className="flex items-center justify-between text-[11px] font-semibold text-[#425446] dark:text-[#A3B8A8] mb-1.5">
            <span>{language === 'id' ? 'Progres Moderasi' : 'Moderation Progress'}</span>
            <span className="tabular-nums text-[#0B1B10] dark:text-white font-bold">{resolvedPct}%</span>
          </div>
          <div className="h-2 rounded-full bg-[#C7DAC8] dark:bg-[#1E3323] overflow-hidden">
            <div
              style={{ width: `${resolvedPct}%` }}
              className="h-full rounded-full bg-[#15803D] dark:bg-[#22C55E] transition-[width] duration-300"
            />
          </div>
        </div>

        <Link
          to="/food-requests"
          className="inline-flex items-center space-x-1.5 text-xs font-bold text-[#0B1B10] dark:text-[#B8FF3B] hover:opacity-80 transition-opacity group"
        >
          <span>{language === 'id' ? 'Buka Antrean Moderasi' : 'Review Food Queue'}</span>
          <ArrowRight className="w-3.5 h-3.5 transition-transform duration-200 group-hover:translate-x-0.5" />
        </Link>
      </div>
    </div>
  );
};
