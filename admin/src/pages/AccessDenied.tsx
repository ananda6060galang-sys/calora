import React from 'react';
import { useNavigate } from 'react-router-dom';
import { useAdmin } from '../context/AdminContext';
import { useThemeLanguage } from '../context/ThemeLanguageContext';
import { ShieldAlert, ArrowLeft } from 'lucide-react';

export const AccessDenied: React.FC = () => {
  const { logout } = useAdmin();
  const { language } = useThemeLanguage();
  const navigate = useNavigate();

  const handleReturnToLogin = async () => {
    await logout();
    navigate('/login');
  };

  return (
    <div className="min-h-screen w-screen bg-[#E9EFE8] dark:bg-[#0B140E] flex items-center justify-center p-6 select-none font-sans">
      <div className="w-full max-w-md bg-white dark:bg-[#141C17] rounded-[24px] shadow-soft border border-[#E3EAE5] dark:border-[#243025] p-8 text-center space-y-5">
        <div className="w-14 h-14 rounded-2xl bg-rose-50 dark:bg-rose-950/50 text-rose-600 dark:text-rose-400 mx-auto flex items-center justify-center">
          <ShieldAlert className="w-8 h-8" />
        </div>

        <div className="space-y-1.5">
          <h2 className="text-2xl font-bold text-[#0B1B10] dark:text-[#FAFAFA]">
            {language === 'id' ? 'Akses Ditolak' : 'Access Denied'}
          </h2>
          <p className="text-sm text-[#5E6D61] dark:text-[#98A89A] font-medium">
            {language === 'id'
              ? 'Konsol ini khusus untuk administrator. Akun Anda tidak memiliki izin membuka halaman ini.'
              : 'This console is restricted to administrators. Your account does not have permission to view this resource.'}
          </p>
        </div>

        <div className="p-4 bg-[#EDF4ED] dark:bg-[#152218] rounded-xl text-left border border-[#CDE6CE] dark:border-[#233727]">
          <p className="text-sm font-semibold text-[#0B1B10] dark:text-zinc-200">
            {language === 'id' ? 'Peran sesi saat ini:' : 'Current session role:'}{' '}
            <strong className="text-[#15803D] dark:text-[#B8FF3B]">user</strong>
          </p>
          <p className="text-xs text-[#2E4A33] dark:text-[#98B89E] mt-1.5">
            {language === 'id'
              ? 'Untuk melihat catatan makanan dan workout pribadi, silakan buka aplikasi mobile Calora.'
              : 'To view personal food logs and workouts, please open the Calora mobile application.'}
          </p>
        </div>

        <button
          onClick={handleReturnToLogin}
          className="w-full py-3 bg-[#0B1B10] hover:bg-[#163220] dark:bg-[#B8FF3B] dark:hover:bg-[#a6eb30] text-[#B8FF3B] dark:text-[#0C2417] font-bold text-sm rounded-full transition-colors flex items-center justify-center space-x-2 cursor-pointer"
        >
          <ArrowLeft className="w-4 h-4" />
          <span>{language === 'id' ? 'Kembali ke Login Admin' : 'Return to Admin Login'}</span>
        </button>
      </div>
    </div>
  );
};
